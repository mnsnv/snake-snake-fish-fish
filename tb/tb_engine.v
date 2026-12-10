`timescale 1ns/1ps
// Integration TESTBENCH TEMPLATE. Edit the DUT port mapping below to match
// the actual rtl/game_engine.v. Do not report PASS until connected to real RTL.
module tb_engine;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset = 1, start_round = 0, game_tick = 0;
  reg [1:0] p1_direction = 2'd1, p2_direction = 2'd3;
  reg [1:0] map_sel = 0;
  wire [4:0] p1_x, p2_x;
  wire [4:0] p1_y, p2_y;
  wire [9:0] p1_score, p2_score;
  wire round_done;
  wire [1:0] winner; // proposed: 0=draw, 1=P1, 2=P2
  integer checks = 0, failures = 0;

`ifdef CONNECT_REAL_ENGINE
  // EDIT THIS PORT MAPPING. These are proposed signal names, NOT confirmed RTL ports.
  game_engine dut (
    .clk(clk), .reset(reset), .start_round(start_round), .game_tick(game_tick),
    .p1_direction(p1_direction), .p2_direction(p2_direction),
    .map_sel(map_sel), .p1_x(p1_x), .p1_y(p1_y),
    .p2_x(p2_x), .p2_y(p2_y),
    .p1_score(p1_score), .p2_score(p2_score),
    .round_done(round_done), .winner(winner)
  );
`endif

  task tick_once;
    begin
      @(negedge clk); game_tick = 1;
      @(negedge clk); game_tick = 0;
      repeat (2) @(negedge clk);
    end
  endtask
  task check;
    input condition;
    input [8*90-1:0] label;
    begin
      checks = checks + 1;
      if (condition !== 1'b1) begin failures = failures + 1; $display("FAIL: %0s", label); end
      else $display("PASS: %0s", label);
    end
  endtask
  initial begin
    $dumpfile("tb_engine.vcd"); $dumpvars(0, tb_engine);
`ifndef CONNECT_REAL_ENGINE
    $display("NOT RUN: Connect this testbench to REAL rtl/game_engine.v first.");
    $display("Edit DUT ports then define CONNECT_REAL_ENGINE in simulation settings.");
    $finish;
`else
    repeat (4) @(negedge clk); reset = 0;
    @(negedge clk); start_round = 1;
    @(negedge clk); start_round = 0;
    repeat (2) @(negedge clk);
    check(p1_x < 32 && p1_y < 24 && p2_x < 32 && p2_y < 24,
          "initial head coordinates inside 32x24 arena");
    begin : movement
      reg [4:0] x1_before, y1_before, x2_before, y2_before;
      x1_before = p1_x; y1_before = p1_y;
      x2_before = p2_x; y2_before = p2_y;
      tick_once;
      check((p1_x != x1_before || p1_y != y1_before) &&
            (p2_x != x2_before || p2_y != y2_before),
            "both snakes advance on common game tick");
    end
    repeat (35) tick_once;
    check(p1_x < 32 && p1_y < 24 && p2_x < 32 && p2_y < 24,
          "head coordinates remain bounded after ticks");
    // TODO: For food, growth, special pickups, collisions and shrinking:
    // expose deterministic force-food / force-position test inputs in the
    // actual DUT, then add assertions checking the expected state changes.
    if (failures == 0) $display("PARTIAL PASS: %0d engine checks; coverage incomplete", checks);
    else $display("FAIL: %0d/%0d engine checks failed", failures, checks);
    $finish;
`endif
  end
endmodule
