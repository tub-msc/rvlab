// SPDX-License-Identifier: SHL-2.1
// SPDX-FileCopyrightText: 2026 RVLab Contributors

// Version of rvlab_bram_main_writer for RTL simulation. See
// rvlab_load_bypass_jtag.

module rvlab_bram_main_writer;

  function void write_word(input int unsigned word_addr, input bit [31:0] data);
    system_tb.board.DUT.core_i.mem_i.mem[word_addr] = data;
  endfunction

endmodule
