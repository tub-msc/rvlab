// SPDX-License-Identifier: SHL-2.1
// SPDX-FileCopyrightText: 2026 RVLab Contributors

// Version of rvlab_bram_main_writer for netlist simulation. See
// rvlab_load_bypass_jtag.
//
// In the netlist, the main memory consists of 64 block RAM cells (RAMB36E1),
// each of which holds one bit of 32768 words: Cell mem_reg_<BYTE>_<HALF>_<BIT>
// holds bit 8*BYTE+BIT of the words HALF*32768 to HALF*32768+32767.
//
// If Vivado maps the memory differently, e.g. because its size was changed,
// the cells below do not exist and elaboration of the testbench fails. This
// file must then be adapted to the cells found in the netlist (properties
// ram_addr_begin, ram_addr_end, ram_slice_begin and ram_slice_end).

// Memory array within the Xilinx simulation model of a block RAM cell:
`define RVLAB_BRAM_MAIN_CELL(BYTE, HALF, BIT) \
  system_tb.board.DUT.core_i.mem_i.mem_reg_``BYTE``_``HALF``_``BIT``.gen_tdp.INT_RAMB_TDP.mem

module rvlab_bram_main_writer;

  function void write_word(input int unsigned word_addr, input bit [31:0] data);
    if (word_addr < 32768) begin
      `RVLAB_BRAM_MAIN_CELL(0, 0, 0)[word_addr] = data[0];
      `RVLAB_BRAM_MAIN_CELL(0, 0, 1)[word_addr] = data[1];
      `RVLAB_BRAM_MAIN_CELL(0, 0, 2)[word_addr] = data[2];
      `RVLAB_BRAM_MAIN_CELL(0, 0, 3)[word_addr] = data[3];
      `RVLAB_BRAM_MAIN_CELL(0, 0, 4)[word_addr] = data[4];
      `RVLAB_BRAM_MAIN_CELL(0, 0, 5)[word_addr] = data[5];
      `RVLAB_BRAM_MAIN_CELL(0, 0, 6)[word_addr] = data[6];
      `RVLAB_BRAM_MAIN_CELL(0, 0, 7)[word_addr] = data[7];
      `RVLAB_BRAM_MAIN_CELL(1, 0, 0)[word_addr] = data[8];
      `RVLAB_BRAM_MAIN_CELL(1, 0, 1)[word_addr] = data[9];
      `RVLAB_BRAM_MAIN_CELL(1, 0, 2)[word_addr] = data[10];
      `RVLAB_BRAM_MAIN_CELL(1, 0, 3)[word_addr] = data[11];
      `RVLAB_BRAM_MAIN_CELL(1, 0, 4)[word_addr] = data[12];
      `RVLAB_BRAM_MAIN_CELL(1, 0, 5)[word_addr] = data[13];
      `RVLAB_BRAM_MAIN_CELL(1, 0, 6)[word_addr] = data[14];
      `RVLAB_BRAM_MAIN_CELL(1, 0, 7)[word_addr] = data[15];
      `RVLAB_BRAM_MAIN_CELL(2, 0, 0)[word_addr] = data[16];
      `RVLAB_BRAM_MAIN_CELL(2, 0, 1)[word_addr] = data[17];
      `RVLAB_BRAM_MAIN_CELL(2, 0, 2)[word_addr] = data[18];
      `RVLAB_BRAM_MAIN_CELL(2, 0, 3)[word_addr] = data[19];
      `RVLAB_BRAM_MAIN_CELL(2, 0, 4)[word_addr] = data[20];
      `RVLAB_BRAM_MAIN_CELL(2, 0, 5)[word_addr] = data[21];
      `RVLAB_BRAM_MAIN_CELL(2, 0, 6)[word_addr] = data[22];
      `RVLAB_BRAM_MAIN_CELL(2, 0, 7)[word_addr] = data[23];
      `RVLAB_BRAM_MAIN_CELL(3, 0, 0)[word_addr] = data[24];
      `RVLAB_BRAM_MAIN_CELL(3, 0, 1)[word_addr] = data[25];
      `RVLAB_BRAM_MAIN_CELL(3, 0, 2)[word_addr] = data[26];
      `RVLAB_BRAM_MAIN_CELL(3, 0, 3)[word_addr] = data[27];
      `RVLAB_BRAM_MAIN_CELL(3, 0, 4)[word_addr] = data[28];
      `RVLAB_BRAM_MAIN_CELL(3, 0, 5)[word_addr] = data[29];
      `RVLAB_BRAM_MAIN_CELL(3, 0, 6)[word_addr] = data[30];
      `RVLAB_BRAM_MAIN_CELL(3, 0, 7)[word_addr] = data[31];
    end else begin
      `RVLAB_BRAM_MAIN_CELL(0, 1, 0)[word_addr - 32768] = data[0];
      `RVLAB_BRAM_MAIN_CELL(0, 1, 1)[word_addr - 32768] = data[1];
      `RVLAB_BRAM_MAIN_CELL(0, 1, 2)[word_addr - 32768] = data[2];
      `RVLAB_BRAM_MAIN_CELL(0, 1, 3)[word_addr - 32768] = data[3];
      `RVLAB_BRAM_MAIN_CELL(0, 1, 4)[word_addr - 32768] = data[4];
      `RVLAB_BRAM_MAIN_CELL(0, 1, 5)[word_addr - 32768] = data[5];
      `RVLAB_BRAM_MAIN_CELL(0, 1, 6)[word_addr - 32768] = data[6];
      `RVLAB_BRAM_MAIN_CELL(0, 1, 7)[word_addr - 32768] = data[7];
      `RVLAB_BRAM_MAIN_CELL(1, 1, 0)[word_addr - 32768] = data[8];
      `RVLAB_BRAM_MAIN_CELL(1, 1, 1)[word_addr - 32768] = data[9];
      `RVLAB_BRAM_MAIN_CELL(1, 1, 2)[word_addr - 32768] = data[10];
      `RVLAB_BRAM_MAIN_CELL(1, 1, 3)[word_addr - 32768] = data[11];
      `RVLAB_BRAM_MAIN_CELL(1, 1, 4)[word_addr - 32768] = data[12];
      `RVLAB_BRAM_MAIN_CELL(1, 1, 5)[word_addr - 32768] = data[13];
      `RVLAB_BRAM_MAIN_CELL(1, 1, 6)[word_addr - 32768] = data[14];
      `RVLAB_BRAM_MAIN_CELL(1, 1, 7)[word_addr - 32768] = data[15];
      `RVLAB_BRAM_MAIN_CELL(2, 1, 0)[word_addr - 32768] = data[16];
      `RVLAB_BRAM_MAIN_CELL(2, 1, 1)[word_addr - 32768] = data[17];
      `RVLAB_BRAM_MAIN_CELL(2, 1, 2)[word_addr - 32768] = data[18];
      `RVLAB_BRAM_MAIN_CELL(2, 1, 3)[word_addr - 32768] = data[19];
      `RVLAB_BRAM_MAIN_CELL(2, 1, 4)[word_addr - 32768] = data[20];
      `RVLAB_BRAM_MAIN_CELL(2, 1, 5)[word_addr - 32768] = data[21];
      `RVLAB_BRAM_MAIN_CELL(2, 1, 6)[word_addr - 32768] = data[22];
      `RVLAB_BRAM_MAIN_CELL(2, 1, 7)[word_addr - 32768] = data[23];
      `RVLAB_BRAM_MAIN_CELL(3, 1, 0)[word_addr - 32768] = data[24];
      `RVLAB_BRAM_MAIN_CELL(3, 1, 1)[word_addr - 32768] = data[25];
      `RVLAB_BRAM_MAIN_CELL(3, 1, 2)[word_addr - 32768] = data[26];
      `RVLAB_BRAM_MAIN_CELL(3, 1, 3)[word_addr - 32768] = data[27];
      `RVLAB_BRAM_MAIN_CELL(3, 1, 4)[word_addr - 32768] = data[28];
      `RVLAB_BRAM_MAIN_CELL(3, 1, 5)[word_addr - 32768] = data[29];
      `RVLAB_BRAM_MAIN_CELL(3, 1, 6)[word_addr - 32768] = data[30];
      `RVLAB_BRAM_MAIN_CELL(3, 1, 7)[word_addr - 32768] = data[31];
    end
  endfunction

endmodule

`undef RVLAB_BRAM_MAIN_CELL
