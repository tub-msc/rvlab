// SPDX-License-Identifier: SHL-2.1
// SPDX-FileCopyrightText: 2026 RVLab Contributors

// Writes software directly into the main memory (rvlab_bram_main) instead of
// transferring it through JTAG and the debug module. This is a shortcut to
// save simulation time. It is only part of the testbench if LOAD_BYPASS_JTAG
// is defined; the flow then compiles the files in this directory.
//
// How a memory word is stored depends on what is simulated. The memory access
// itself is therefore delegated to rvlab_bram_main_writer, which exists in
// one version for RTL and one for netlist simulation.

module rvlab_load_bypass_jtag;

  // Address range of bram_main, see xbar_main.hjson.
  localparam bit [31:0] BaseAddr = 32'h0000_0000;
  localparam bit [31:0] SizeByte = 32'h0004_0000;

  rvlab_bram_main_writer writer ();

  // Same input file and same effect on the memory as
  // rvlab_test_utils.dm_load_delta, but without consuming simulation time.
  task load_delta(string delta_filename, inout int errcnt);
    bit [31:0] addr;
    bit [31:0] offset;
    bit [31:0] i;
    string s;
    int f;
    int r;

    f = $fopen(delta_filename, "r");
    if (f == 0) begin
      $error("load_delta: could not open delta file %s.", delta_filename);
      errcnt++;
      return;
    end

    addr = '0;

    while (!$feof(f)) begin
      r = $fscanf(f, "%s %x", s, i);
      if (r != 2) begin
        if (!$feof(f)) begin
          $error("load_delta: fscanf could not parse line in delta file.");
          errcnt++;
        end
        break;
      end
      if (s == "addr") begin
        addr = i;
      end else if (s == "data") begin
        offset = addr - BaseAddr;
        if (offset >= SizeByte || offset[1:0] != '0) begin
          $error("load_delta: address %08x is not a word in bram_main.", addr);
          errcnt++;
        end else begin
          writer.write_word(offset >> 2, i);
        end
        addr += 4;
      end else begin
        $error("load_delta: unexpected line in delta file.");
        errcnt++;
      end
    end

    $fclose(f);

  endtask

endmodule
