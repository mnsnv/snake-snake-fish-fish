`timescale 1ns/1ps
module video_clock(input clk100, output pixel_clk, output locked);
    // 100 MHz * 31.5 / 5 / 25 = 25.2 MHz (800 * 525 * 60).
`ifdef PORTABLE_SIM
    reg pixel_model=0;
    always #19.84126984 pixel_model = !pixel_model;
    assign pixel_clk = pixel_model;
    reg [3:0] startup=0;
    always @(posedge clk100) startup <= {startup[2:0],1'b1};
    assign locked = startup[3];
`else
    wire raw, fb, fb_global;
    MMCME2_BASE #(.CLKIN1_PERIOD(10.0), .CLKFBOUT_MULT_F(31.5),
        .DIVCLK_DIVIDE(5), .CLKOUT0_DIVIDE_F(25.0)) pll (
        .CLKIN1(clk100), .RST(1'b0), .PWRDWN(1'b0), .CLKFBIN(fb_global),
        .CLKFBOUT(fb), .CLKOUT0(raw), .LOCKED(locked));
    BUFG fb_buf(.I(fb), .O(fb_global));
    BUFG pixel_buf(.I(raw), .O(pixel_clk));
`endif
endmodule

module reset_control #(parameter FILTER_CYCLES=252000) (
    input clk, locked, button, output reset
);
    (* ASYNC_REG="TRUE" *) reg [1:0] lock_pipe=0, button_pipe=0;
    reg pressed=0;
    reg [18:0] count=0;
    always @(posedge clk or negedge locked)
        if (!locked) lock_pipe <= 0;
        else lock_pipe <= {lock_pipe[0],1'b1};
    always @(posedge clk) begin
        button_pipe <= {button_pipe[0],button};
        if (!lock_pipe[1]) begin pressed <= 0; count <= 0; end
        else if (button_pipe[1]==pressed) count <= 0;
        else if (count==FILTER_CYCLES-1) begin pressed<=button_pipe[1]; count<=0; end
        else count<=count+1'b1;
    end
    assign reset = !lock_pipe[1] || pressed;
endmodule

module game_tick #(parameter DIVISOR=2100000) (
    input clk, reset, enable, output tick
);
    reg [21:0] count;
    assign tick = enable && count==DIVISOR-1;
    always @(posedge clk)
        if (reset || !enable || tick) count <= 0;
        else count <= count+1'b1;
endmodule

module vga_sync(input clk, reset, output reg [9:0] x,y, output active, hs, vs);
    always @(posedge clk) begin
        if (reset) begin x<=0; y<=0; end
        else if (x==799) begin x<=0; y<= y==524 ? 0 : y+1'b1; end
        else x<=x+1'b1;
    end
    assign active=x<640 && y<480;
    assign hs=!(x>=656 && x<752);
    assign vs=!(y>=490 && y<492);
endmodule
