# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: 2026 RVLab Contributors

"""
Workaround for an XSim SDF back-annotation bug (seen with Vivado 2025.2):

XSim applies INTERCONNECT (and PORT) delays by the *leaf* instance name and
pin name only, ignoring the hierarchical path. When several primitives in
different modules share the same leaf name (e.g. "q_reg[0]", "clkbuf_i",
or "P" inside OBUFDS / OBUFTDS macros), the first INTERCONNECT delay in the
SDF file for <leaf>/<pin> is applied to all of them. IOPATH delays are not
affected.

This module renames all primitive instances with non-unique leaf names in a
Vivado timesim netlist (write_verilog -mode timesim) and in the matching SDF
file (write_sdf), so that every primitive has a globally unique leaf name.
"""

import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

_re_module = re.compile(r'^module (\S+)')
_re_ports_start = re.compile(r'^ {7}\(')
_re_type_params = re.compile(r'^  (\S+) #\($')
_re_split_path = re.compile(r'(?<!\\)/')

def _plain(name: str) -> str:
    """Verilog identifier (possibly escaped) -> plain name"""
    return name[1:] if name.startswith('\\') else name

def _sdf_escape(plain: str) -> str:
    return re.sub(r'([^A-Za-z0-9_])', r'\\\1', plain)

_re_hier_assign = re.compile(r'^(\s*initial assign )(\\\S+ |[A-Za-z_][A-Za-z0-9_$]*)(\s*\..*)$')

def _parse_netlist(lines):
    """
    Returns:
        modules: {module: [(type, name, name_line_idx)]}
        hier_refs: {module: [line_idx]} of "initial assign <inst>.<var> = ..." lines
    """
    modules = {}
    hier_refs = defaultdict(list)
    cur = None
    for i, line in enumerate(lines):
        m = _re_module.match(line)
        if m:
            cur = m.group(1)
            modules[cur] = []
            continue
        if line.startswith('endmodule'):
            cur = None
            continue
        if cur is None:
            continue
        if _re_hier_assign.match(line):
            hier_refs[cur].append(i)
            continue
        if not _re_ports_start.match(line):
            continue
        prev = lines[i-1]
        tokens = prev.split()
        if len(tokens) == 2:
            modules[cur].append((tokens[0], tokens[1], i-1))
            continue
        if len(tokens) != 1:
            raise ValueError(f"Cannot parse instance name in line {i}: {prev!r}")
        name = tokens[0]
        # Find type in preceding "  TYPE #(" line:
        for j in range(i-2, max(i-2000, 0), -1):
            mt = _re_type_params.match(lines[j])
            if mt:
                modules[cur].append((mt.group(1), name, i-1))
                break
        else:
            raise ValueError(f"Cannot find type of instance {name} (line {i})")
    return modules, hier_refs

def uniquify(netlist_in: Path, sdf_in: Path, netlist_out: Path, sdf_out: Path, suffix: str='__xu'):
    """
    Writes copies of netlist and SDF file with unique leaf names for
    all primitive instances.

    Returns: Number of renamed primitive instances.
    """
    lines = Path(netlist_in).read_text().split('\n')
    modules, hier_refs = _parse_netlist(lines)

    # Find top module and check that every module is instantiated at most once
    inst_count = Counter()
    for insts in modules.values():
        for typ, _, _ in insts:
            if typ in modules:
                inst_count[typ] += 1
    top = None
    with open(sdf_in) as f:
        for line in f:
            m = re.match(r'\s*\(DESIGN "(\S+)"\)', line)
            if m:
                top = m.group(1)
                break
    if top not in modules or inst_count[top] != 0:
        raise ValueError(f"SDF design {top} not found as top module in netlist.")
    multi = [m for m, n in inst_count.items() if n > 1]
    if multi:
        raise ValueError(f"Modules instantiated more than once (netlist not uniquified?): {multi[:10]}")

    # Collect all primitive instances with their hierarchical path:
    prims = [] # (path_components (plain), module, line_idx)
    def walk(mod, path):
        for typ, name, idx in modules[mod]:
            p = path + [_plain(name)]
            if typ in modules:
                walk(typ, p)
            else:
                prims.append((p, mod, idx))
    sys.setrecursionlimit(max(10000, sys.getrecursionlimit()))
    walk(top, [])

    leaf_count = Counter(p[-1] for p, _, _ in prims)
    rename_sdf = {} # escaped sdf path -> escaped sdf path
    rename_mod = defaultdict(dict) # module -> {old plain name: new plain name}
    n = 0
    for p, mod, idx in prims:
        leaf = p[-1]
        if leaf_count[leaf] < 2:
            continue
        n += 1
        new_leaf = f"{leaf}{suffix}{n}"
        # Replace the instance name (last token) in the name line:
        line = lines[idx]
        old = line.split()[-1]
        prefix = line[:line.rindex(old)]
        if old.startswith('\\'):
            lines[idx] = f"{prefix}\\{new_leaf} "
        else:
            lines[idx] = f"{prefix}{new_leaf}"
        old_path = '/'.join(_sdf_escape(c) for c in p)
        new_path = '/'.join(_sdf_escape(c) for c in p[:-1] + [new_leaf])
        rename_sdf[old_path] = new_path
        rename_mod[mod][leaf] = new_leaf

    # Update hierarchical references to renamed instances
    # (e.g. "initial assign \\q_reg[0] .notifier = 1'bx;"):
    for mod, idxs in hier_refs.items():
        for idx in idxs:
            m = _re_hier_assign.match(lines[idx])
            old = m.group(2).strip()
            new = rename_mod[mod].get(_plain(old))
            if new is None:
                continue
            new = f"\\{new} " if old.startswith('\\') else new
            lines[idx] = f"{m.group(1)}{new}{m.group(3)}"

    Path(netlist_out).write_text('\n'.join(lines))

    all_prims_sdf = set('/'.join(_sdf_escape(c) for c in p) for p, _, _ in prims)

    def map_pin(pin_path):
        parts = _re_split_path.split(pin_path)
        inst = '/'.join(parts[:-1])
        if inst not in all_prims_sdf:
            raise ValueError(f"SDF pin {pin_path} does not belong to a known primitive.")
        return rename_sdf.get(inst, inst) + '/' + parts[-1]

    re_instance = re.compile(r'^(\s*\(INSTANCE )(\S+)\)\s*$')
    re_interconnect = re.compile(r'^(\s*\(INTERCONNECT )(\S+) (\S+)( .*)$')
    re_top_instance = re.compile(r'^\s*\(INSTANCE\s*\)\s*$')
    re_divider = re.compile(r'^\s*\(DIVIDER (\S+)\)\s*$')
    re_port = re.compile(r'^\s*\(PORT ')
    # Defensive check, independent of the netlist parsing above: In the output
    # SDF, every INTERCONNECT destination leaf/pin must belong to exactly one
    # instance path. Otherwise, XSim would still apply wrong delays.
    leaf_pin_insts = {} # (leaf, pin) -> instance path
    with open(sdf_in) as fi, open(sdf_out, 'w') as fo:
        for line in fi:
            m = re_instance.match(line)
            if m:
                inst = m.group(2)
                if inst not in all_prims_sdf:
                    raise ValueError(f"SDF instance {inst} is not a known primitive.")
                line = f"{m.group(1)}{rename_sdf.get(inst, inst)})\n"
            else:
                m = re_interconnect.match(line)
                if m:
                    line = f"{m.group(1)}{map_pin(m.group(2))} {map_pin(m.group(3))}{m.group(4)}\n"
                    dst = _re_split_path.split(re_interconnect.match(line).group(3))
                    inst = '/'.join(dst[:-1])
                    prev = leaf_pin_insts.setdefault((dst[-2], dst[-1]), inst)
                    if prev != inst:
                        raise ValueError(f"Leaf/pin {dst[-2]}/{dst[-1]} still not unique "
                            f"after renaming: {prev}, {inst}")
                elif re_port.match(line):
                    raise ValueError("SDF PORT delays are not supported.")
                elif ('(INSTANCE' in line and not re_top_instance.match(line)) \
                        or '(INTERCONNECT' in line:
                    # Unexpected formatting: Passing such lines through
                    # unchanged would silently drop delays of renamed instances.
                    raise ValueError(f"Cannot parse SDF line: {line.strip()!r}")
                elif (m := re_divider.match(line)) and m.group(1) != '/':
                    raise ValueError(f"Unsupported SDF hierarchy divider: {m.group(1)!r}")
            fo.write(line)
    return n

if __name__ == '__main__':
    if len(sys.argv) != 5:
        print(f"Usage: {sys.argv[0]} netlist_in sdf_in netlist_out sdf_out")
        sys.exit(1)
    n = uniquify(*sys.argv[1:])
    print(f"Renamed {n} primitive instances.")
