module score_digits(input clk, input [9:0] score, output reg [11:0] digits);
    integer bit_index;
    reg [11:0] bcd;
    always @* begin
        bcd=0;
        for (bit_index=9; bit_index>=0; bit_index=bit_index-1) begin
            if (bcd[3:0]>=5) bcd[3:0]=bcd[3:0]+4'd3;
            if (bcd[7:4]>=5) bcd[7:4]=bcd[7:4]+4'd3;
            if (bcd[11:8]>=5) bcd[11:8]=bcd[11:8]+4'd3;
            bcd={bcd[10:0],score[bit_index]};
        end
    end
    always @(posedge clk) digits<=bcd;
endmodule

module seven_segment(input clk, reset, input [11:0] p1,p2,
    output reg [7:0] an, output reg [6:0] seg, output dp);
    reg [14:0] scan;
    reg [3:0] digit;
    always @(posedge clk) if (reset) scan<=0; else scan<=scan+1'b1;
    always @* begin
        an=~(8'b1<<scan[14:12]);
        case (scan[14:12])
            7: digit=p1[11:8];
            6: digit=p1[7:4];
            5: digit=p1[3:0];
            2: digit=p2[11:8];
            1: digit=p2[7:4];
            0: digit=p2[3:0];
            default: begin an=8'hff; digit=0; end
        endcase
        // {g,f,e,d,c,b,a}, active low.
        case (digit)
            0: seg=7'h40; 1: seg=7'h79; 2: seg=7'h24; 3: seg=7'h30;
            4: seg=7'h19; 5: seg=7'h12; 6: seg=7'h02; 7: seg=7'h78;
            8: seg=7'h00; 9: seg=7'h10; default: seg=7'h7f;
        endcase
    end
    assign dp=1;
endmodule

module sound_ctrl #(parameter CLOCK_HZ=25200000) (
    input clk, reset, enabled, playing, eat_event, result_event, input [1:0] kind,
    output pull_low, output shutdown_n
);
    reg [23:0] remaining;
    reg [16:0] divider, half_period;
    reg level;
    // Four descending square-wave notes, 125 ms each.
    localparam JINGLE_BEAT=CLOCK_HZ/8;
    reg [1:0] notes_left;

    always @(posedge clk) begin
        if (reset || !enabled) begin notes_left<=0; remaining<=0; divider<=0; level<=0; end
        else if (result_event || eat_event) begin
            notes_left<=result_event ? 3 : 0;
            remaining<=result_event ? JINGLE_BEAT : CLOCK_HZ/10;
            half_period<=result_event ? CLOCK_HZ/(2*784) : kind==1 ? CLOCK_HZ/2640 :
                         kind==2 ? CLOCK_HZ/3520 : CLOCK_HZ/1760;
            divider<=0;
            level<=0;
        end else if (remaining==1 && notes_left!=0) begin
            case (notes_left)
                3: half_period<=CLOCK_HZ/(2*659);
                2: half_period<=CLOCK_HZ/(2*523);
                default: half_period<=CLOCK_HZ/(2*392);
            endcase
            notes_left<=notes_left-1'b1;
            remaining<=JINGLE_BEAT;
            divider<=0;
            level<=0;
        end else if (remaining!=0) begin
            remaining<=remaining-1'b1;
            if (divider==half_period-1) begin level<=!level; divider<=0; end
            else divider<=divider+1'b1;
        end
    end
    // Sixteen eighth notes at 120 BPM, starting afresh each round.
    localparam NOTE_CLOCKS = CLOCK_HZ/4;
    reg [23:0] beat_count;
    reg [3:0] step;
    reg [16:0] music_divider;
    reg music_level;
    reg [16:0] music_period;
    always @* begin
        case (step)
            0, 8:      music_period = CLOCK_HZ/(2*262); // C4
            1, 5, 14:  music_period = CLOCK_HZ/(2*330); // E4
            2, 4, 10:  music_period = CLOCK_HZ/(2*392); // G4
            3, 11:     music_period = CLOCK_HZ/(2*440); // A4
            6, 13:     music_period = CLOCK_HZ/(2*294); // D4
            9, 12:     music_period = CLOCK_HZ/(2*349); // F4
            default:   music_period = 0;                // rest
        endcase
    end
    always @(posedge clk) begin
        if (reset || !playing || beat_count == NOTE_CLOCKS-1) begin
            beat_count <= 0;
            step <= reset || !playing ? 4'd0 : step+1'b1;
            music_divider <= 0;
            music_level <= 0;
        end else begin
            beat_count <= beat_count+1'b1;
            if (music_period != 0 && music_divider == music_period-1'b1) begin
                music_divider <= 0;
                music_level <= !music_level;
            end else music_divider <= music_divider+1'b1;
        end
    end

    // Mix both square waves into PWM, with the effect twice as loud.
    wire music_voice = playing && music_period != 0 &&
                       beat_count < NOTE_CLOCKS-NOTE_CLOCKS/8;
    wire effect_voice = remaining != 0;
    wire [3:0] music_sample = !music_voice ? 4'd2 : music_level ? 4'd4 : 4'd0;
    wire [3:0] effect_sample = !effect_voice ? 4'd4 : level ? 4'd8 : 4'd0;
    wire [3:0] threshold = 4'd2 + music_sample + effect_sample;
    reg [3:0] carrier;
    always @(posedge clk)
        if (reset) carrier <= 0;
        else carrier <= carrier+1'b1;

    // Onboard analog circuit supplies the pull-up. Drive low or release.
    assign shutdown_n = !reset && enabled && (playing || effect_voice);
    assign pull_low = shutdown_n && carrier < threshold;
endmodule
