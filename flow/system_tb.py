# SPDX-License-Identifier: Apache-2.0
# SPDX-FileCopyrightText: 2024 RVLab Contributors

from pydesignflow import Block, task, Result
from .tools import questasim, xsim, vivado
from .tools.xsim_uniquify import uniquify
import shutil

class SystemTb(Block):
    """System testbench"""
    name = "system_tb"

    def setup(self):
        self.src_dir = self.flow.base_dir / "src"
        self.design_dir = self.src_dir / "design"

    def simulate(self, simulator, cwd, srcs, sw, libs=[], netlist=None, sdf={}, batch=False):
        """Generic function that is called by all sim_... tasks."""

        plusargs = {"jtag_prog_mem":sw.deltafile}
        top_modules = [self.name, 'glbl']

        verilog_srcs = srcs.design_srcs + srcs.tb_srcs
        if netlist:
            verilog_srcs.append(netlist)

        if 'LOAD_BYPASS_JTAG' in srcs.defines:
            # The testbench writes software directly to the main memory. How
            # to do this differs between RTL and netlist:
            writer = "netlist" if netlist else "rtl"
            bypass_dir = self.src_dir / "tb/load_bypass_jtag"
            verilog_srcs += [
                bypass_dir / "rvlab_load_bypass_jtag.sv",
                bypass_dir / f"rvlab_bram_main_writer_{writer}.sv",
            ]

        kwargs = {}

        if simulator == 'questasim':
            sim = questasim.simulate
            wave_do = [
                self.design_dir / f"wave/riscv.radix.do",
                self.design_dir / f"wave/{self.name}.do",
            ]
        elif simulator == 'xsim':
            sim = xsim.simulate
            wave_do = self.design_dir / f"wave/{self.name}.xsim.wcfg"
        else:
            raise ValueError(f"Unknown simulator '{simulator}'")
        
        # Copy XADC temperature input file
        shutil.copyfile(
            self.design_dir / "ip/design.txt",
            cwd / 'design.txt'
        )

        sim(
            verilog_srcs,
            top_modules,
            cwd=cwd,
            include_dirs=srcs.include_dirs,
            defines=srcs.defines,
            plusargs=plusargs,
            libs=libs,
            batch_mode=batch,
            sdf=sdf,
            wave_do=wave_do,
            **kwargs
            )

    # QuestaSim tasks
    # ---------------

    @task(requires={
        'srcs':'srcs.srcs_noddr',
        'sw':'sw.delta',
        'unisims':'simlibs_questa.unisims',
        })
    def sim_rtl_questa(self, cwd, srcs, sw, unisims):
        """RTL simulation with QuestaSim"""
        self.simulate('questasim', cwd, srcs, sw,
            libs=[unisims.lib])

    @task(requires={
        'srcs':'srcs.srcs',
        'sw':'sw.delta',
        'unisims':'simlibs_questa.unisims',
        'secureip':'simlibs_questa.secureip',
        })
    def sim_rtl_questa_ddr(self, cwd, srcs, sw, unisims, secureip):
        """RTL simulation with QuestaSim including DDR3"""
        self.simulate('questasim', cwd, srcs, sw,
            libs=[unisims.lib, secureip.lib])

    @task(requires={
        'srcs':'srcs.srcs_noddr',
        'sw':'sw.delta',
        'unisims':'simlibs_questa.unisims',
        }, hidden=True)
    def sim_rtl_questa_batch(self, cwd, srcs, sw, unisims):
        """RTL simulation with QuestaSim (batch mode)"""
        self.simulate('questasim', cwd, srcs, sw,
            libs=[unisims.lib],
            batch=True)

    @task(requires={
        'srcs':'srcs.srcs',
        'sw':'sw.delta',
        'unisims':'simlibs_questa.unisims',
        'secureip':'simlibs_questa.secureip',
        'syn':'fpga_top.syn',
        })
    def sim_synfunc_questa(self, cwd, srcs, sw, unisims, secureip, syn):
        """Post-synthesis functional simulation with QuestaSim"""
        self.simulate(
            'questasim', cwd, srcs, sw,
            libs=[unisims.lib, secureip.lib],
            netlist=syn.verilog_funcsim)

    @task(requires={
        'srcs':'srcs.srcs',
        'sw':'sw.delta',
        'simprims':'simlibs_questa.simprims',
        'secureip':'simlibs_questa.secureip',
        'pnr':'fpga_top.pnr',
        })
    def sim_pnrtime_questa(self, cwd, srcs, sw, simprims, secureip, pnr):
        """Post-PNR timing simulation with QuestaSim"""
        self.simulate('questasim', cwd, srcs, sw,
            libs=[simprims.lib, secureip.lib],
            netlist=pnr.verilog_timesim,
            sdf={'system_tb/board/DUT':pnr.sdf})

    # Vivado XSim tasks
    # -----------------

    @task(requires={
        'srcs':'srcs.srcs_noddr',
        'sw':'sw.delta',
        })
    def sim_rtl_xsim(self, cwd, srcs, sw):
        """RTL simulation with XSim"""
        self.simulate('xsim', cwd, srcs, sw,
            libs=['unisims_ver', 'secureip']) # Xilinx XSim has this as builtin library. 

    @task(requires={
        'srcs':'srcs.srcs',
        'sw':'sw.delta',
        })
    def sim_rtl_xsim_ddr(self, cwd, srcs, sw):
        """RTL simulation with XSim including DDR3"""
        self.simulate('xsim', cwd, srcs, sw,
            libs=['unisims_ver', 'secureip']) # Xilinx XSim has this as builtin library. 

    @task(requires={
        'srcs':'srcs.srcs',
        'sw':'sw.delta',
        'syn':'fpga_top.syn',
        })
    def sim_synfunc_xsim(self, cwd, srcs, sw, syn):
        """Post-synthesis functional simulation with XSim"""
        self.simulate('xsim', cwd, srcs, sw,
            libs=['unisims_ver', 'secureip'], # Xilinx XSim has this as builtin library.
            netlist=syn.verilog_funcsim)

    @task(requires={
        'srcs':'srcs.srcs',
        'sw':'sw.delta',
        'pnr':'fpga_top.pnr',
        })
    def sim_pnrfunc_xsim(self, cwd, srcs, sw, pnr):
        """Post-PNR functional simulation with XSim"""
        self.simulate('xsim', cwd, srcs, sw,
            libs=['unisims_ver', 'secureip'], # Xilinx XSim has this as builtin library.
            netlist=pnr.verilog_funcsim)

    @task(requires={
        'srcs':'srcs.srcs',
        'sw':'sw.delta',
        'pnr':'fpga_top.pnr',
        })
    def sim_pnrtime_xsim(self, cwd, srcs, sw, pnr):
        """Post-PNR timing simulation with XSim"""
        # XSim annotates SDF INTERCONNECT delays by leaf instance name + pin,
        # ignoring the hierarchy. Make all leaf instance names unique to
        # work around this (see tools/xsim_uniquify.py).
        netlist = cwd / "rvlab_fpga_top.timesim.uniq.v"
        sdf = cwd / "rvlab_fpga_top.uniq.sdf"
        uniquify(pnr.verilog_timesim, pnr.sdf, netlist, sdf)
        self.simulate('xsim', cwd, srcs, sw,
            libs=['simprims_ver', 'secureip'], # Xilinx XSim has this as builtin library.
            netlist=netlist,
            sdf={'system_tb/board/DUT':sdf})
