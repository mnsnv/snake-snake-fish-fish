// The Nexys USB HID host presents PS/2 Set 2 bytes on F4/B2.
// Receive on filtered falling edges. Incomplete frames and stale prefixes expire.
module keyboard_ctrl #(parameter FRAME_TIMEOUT=50400, PREFIX_TIMEOUT=504000) (
    input clk, reset, ps2_clk, ps2_data, output reg p1_key, p2_key,
    output reg [1:0] direction, output reg enter_key, map_key, mute_key
);
    (* ASYNC_REG="TRUE" *) reg [1:0] clk_sync, data_sync;
    reg [7:0] clock_samples;
    reg filtered, previous;
    always @(posedge clk) begin
        if (reset) begin
            clk_sync <= 3; data_sync <= 3; clock_samples <= 8'hff;
            filtered <= 1; previous <= 1;
        end else begin
            clk_sync <= {clk_sync[0], ps2_clk};
            data_sync <= {data_sync[0], ps2_data};
            clock_samples <= {clock_samples[6:0], clk_sync[1]};
            if (&clock_samples) filtered <= 1;
            if (~|clock_samples) filtered <= 0;
            previous <= filtered;
        end
    end

    reg [3:0] bit_no;
    reg [7:0] data_byte;
    reg parity, extended, released, enter_down, mute_down;
    reg [3:0] map_down;
    wire [1:0] map_index = {extended, data_byte==8'h23 || data_byte==8'h74};
    reg [19:0] elapsed;
    wire bit_in = data_sync[1];
    wire falling = previous && !filtered;
    always @(posedge clk) begin
        p1_key <= 0; p2_key <= 0; enter_key <= 0; map_key <= 0; mute_key <= 0;
        if (reset) begin
            bit_no <= 0; extended <= 0; released <= 0; elapsed <= 0;
            map_down <= 0; enter_down <= 0; mute_down <= 0; direction <= 0;
        end else if (falling) begin
            elapsed <= 0;
            case (bit_no)
                0: if (!bit_in) bit_no <= 1;
                9: begin parity <= bit_in; bit_no <= 10; end
                10: begin
                    bit_no <= 0;
                    if (!bit_in || !((^data_byte)^parity)) begin
                        extended <= 0; released <= 0;
                    end else if (data_byte == 8'he0) extended <= 1;
                    else if (data_byte == 8'hf0) released <= 1;
                    else begin
                        extended <= 0; released <= 0;
                        if (!extended && data_byte==8'h5a) begin
                            enter_down <= !released;
                            enter_key <= !released && !enter_down;
                        end
                        if (!extended && data_byte==8'h3a) begin
                            mute_down <= !released;
                            mute_key <= !released && !mute_down;
                        end
                        if (!released) case ({extended,data_byte})
                            9'h01d: begin p1_key<=1; direction<=0; end // W
                            9'h023: begin p1_key<=1; direction<=1; end // D
                            9'h01b: begin p1_key<=1; direction<=2; end // S
                            9'h01c: begin p1_key<=1; direction<=3; end // A
                            9'h175: begin p2_key<=1; direction<=0; end // up
                            9'h174: begin p2_key<=1; direction<=1; end // right
                            9'h172: begin p2_key<=1; direction<=2; end // down
                            9'h16b: begin p2_key<=1; direction<=3; end // left
                            default: ;
                        endcase
                        // Advance once per physical press.
                        if ((extended && (data_byte==8'h6b || data_byte==8'h74)) ||
                            (!extended && (data_byte==8'h1c || data_byte==8'h23))) begin
                            map_key <= !released && !map_down[map_index];
                            map_down[map_index] <= !released;
                        end
                    end
                end
                default: begin
                    data_byte <= {bit_in,data_byte[7:1]};
                    bit_no <= bit_no + 1'b1;
                end
            endcase
        end else begin
            if (elapsed < PREFIX_TIMEOUT) elapsed <= elapsed + 1'b1;
            if ((bit_no!=0 && elapsed>=FRAME_TIMEOUT) || elapsed>=PREFIX_TIMEOUT) begin
                bit_no <= 0; extended <= 0; released <= 0;
            end
        end
    end
endmodule
