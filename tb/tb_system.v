`timescale 1ns/1ps
// SYSTEM TESTBENCH TEMPLATE: test actual integrated top and keyboard path.
// Edit ports AND observation signals to match rtl/snake2p_top.v.
module tb_system;
  reg clk = 0; always #5 clk = ~clk;
  reg btnc = 0;
  reg ps2_clk = 1, ps2_data = 1;
  wire hsync, vsync;
  wire [3:0] vga_r, vga_g, vga_b;
  integer checks = 0, failures = 0;

`ifdef CONNECT_REAL_SYSTEM
  // ASSUMED PORTS: correct these names and widths to match real top RTL.
  snake2p_top dut (
    .clk(clk), .btnc(btnc), .ps2_clk(ps2_clk), .ps2_data(ps2_data),
    .hsync(hsync), .vsync(vsync),
    .vga_r(vga_r), .vga_g(vga_g), .vga_b(vga_b)
  );
  // Edit these hierarchical paths when RTL state signal names are known.
  wire [1:0] game_state = dut.game_state;
`endif

  // PS/2 set-2 byte transmission: start(0), 8 data LSB first, odd parity, stop(1).
  // This task only applies if the DUT truly exposes a PS/2 clock/data interface.
  task ps2_bit;
    input bit_value;
    begin
      ps2_data = bit_value; #2000;
      ps2_clk = 0; #2000;
      ps2_clk = 1; #2000;
    end
  endtask
  task ps2_send;
    input [7:0] scan;
    integer i;
    reg parity;
    begin
      parity = ~(^scan);
      ps2_bit(0);
      for (i=0; i<8; i=i+1) ps2_bit(scan[i]);
      ps2_bit(parity); ps2_bit(1);
      ps2_data = 1;
      #20000;
    end
  endtask
  task check;
    input condition;
    input [8*90-1:0] label;
    begin
      checks = checks+1;
      if (condition !== 1'b1) begin failures=failures+1; $display("FAIL: %0s",label); end
      else $display("PASS: %0s",label);
    end
  endtask
  initial begin
    $dumpfile("tb_system.vcd"); $dumpvars(0,tb_system);
`ifndef CONNECT_REAL_SYSTEM
    $display("NOT RUN: Connect testbench to real system top-level module first.");
    $display("If USB keyboard goes through a HID bridge, PS/2 injection may not match your RTL.");
    $finish;
`else
    btnc=1; repeat(5) @(negedge clk); btnc=0;
    repeat(5) @(negedge clk);
    check(game_state===2'b00, "BTNC reset enters MENU");
    // PS/2 Set-2 Enter make code = 5A (only valid if RTL uses scan set 2).
    ps2_send(8'h5A);
    repeat(50) @(negedge clk);
    check(game_state===2'b01, "Enter enters MAP_SELECT");
    // Send break code to avoid key-held logic suppressing subsequent Enter.
    ps2_send(8'hF0); ps2_send(8'h5A);
    ps2_send(8'h5A);
    repeat(50) @(negedge clk);
    check(game_state===2'b10, "Enter confirms map and enters PLAYING");
    btnc=1; repeat(5) @(negedge clk); btnc=0;
    repeat(5) @(negedge clk);
    check(game_state===2'b00, "BTNC resets PLAYING to MENU");
    // TODO: winner/game-over requires exposing/forcing a legitimate engine collision.
    if (failures==0) $display("PARTIAL PASS: %0d system checks; game-over not yet covered",checks);
    else $display("FAIL: %0d/%0d system checks failed",failures,checks);
    $finish;
`endif
  end
endmodule
