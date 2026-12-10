`timescale 1ns/1ps
// VGA TESTBENCH TEMPLATE: display timing, scan range, and pixel blanking.
// Adapt the DUT port mapping to the REAL VGA sync module.
module tb_display;
  reg pixel_clk=0; always #20 pixel_clk=~pixel_clk; // 25 MHz, 40 ns period
  reg reset=1;
  wire hsync, vsync, active_video;
  wire [9:0] pixel_x, pixel_y;
  integer checks=0, failures=0;
  integer last_h=-1, last_v=-1, hsync_falls=0, vsync_falls=0;
  reg prev_hs=1, prev_vs=1;

`ifdef CONNECT_REAL_DISPLAY
  // ASSUMED NAMES: replace with actual vga_sync module ports.
  vga_sync dut (
    .pixel_clk(pixel_clk), .reset(reset), .hsync(hsync), .vsync(vsync),
    .active_video(active_video), .pixel_x(pixel_x), .pixel_y(pixel_y)
  );
`endif
  task check;
    input condition;
    input [8*90-1:0] label;
    begin
      checks=checks+1;
      if (condition !== 1'b1) begin failures=failures+1; $display("FAIL: %0s",label); end
      else $display("PASS: %0s",label);
    end
  endtask
  initial begin
    $dumpfile("tb_display.vcd"); $dumpvars(0,tb_display);
`ifndef CONNECT_REAL_DISPLAY
    $display("NOT RUN: Connect this testbench to REAL rtl/vga_sync.v first.");
    $finish;
`else
    repeat(5) @(negedge pixel_clk); reset=0;
    // VGA 640x480 standard full frame 800x525 pixel clocks.
    repeat(800*525+20) begin
      @(negedge pixel_clk);
      if (hsync===1'b0 && prev_hs===1'b1) hsync_falls=hsync_falls+1;
      if (vsync===1'b0 && prev_vs===1'b1) vsync_falls=vsync_falls+1;
      prev_hs=hsync; prev_vs=vsync;
      if (pixel_x > 799 || pixel_y > 524) begin
        failures=failures+1;
        $display("FAIL: Counter out of VGA frame range: (%0d,%0d)",pixel_x,pixel_y);
        $finish;
      end
    end
    check(hsync_falls >= 524 && hsync_falls <= 526,
          "approximately 525 HSYNC pulses per frame");
    check(vsync_falls >= 1, "VSYNC pulse occurs during full frame");
    check(pixel_x <= 799 && pixel_y <= 524, "pixel coordinates within scan range");
    // TODO: Verify RGB/blanking and seven-segment digits after exposing these signals.
    if(failures==0) $display("PARTIAL PASS: %0d display checks; RGB/7seg not covered",checks);
    else $display("FAIL: %0d/%0d display checks failed",failures,checks);
    $finish;
`endif
  end
endmodule
