module snake2p_top #(parameter TICK_DIV=2100000, BUTTON_FILTER=252000) (
    input CLK100MHZ, BTNC, PS2_CLK, PS2_DATA,
    output [3:0] VGA_R, VGA_G, VGA_B, output VGA_HS, VGA_VS,
    output [7:0] AN, output [6:0] SEG, output DP, AUD_PWM, AUD_SD
);
    wire clk,locked,reset;
    video_clock clocks(CLK100MHZ,clk,locked);
    reset_control #(BUTTON_FILTER) resetter(clk,locked,BTNC,reset);
    wire key1,key2,enter_key,map_key,mute_key;
    wire [1:0] direction,state;
    keyboard_ctrl kb(clk,reset,PS2_CLK,PS2_DATA,key1,key2,direction,enter_key,map_key,mute_key);
    reg [1:0] map_id;
    reg sound_on;
    always @(posedge clk) begin
        if (reset) begin map_id<=0; sound_on<=1; end
        else begin
            if (state==1 && map_key) begin
                if (direction==1) map_id <= map_id==2 ? 2'd0 : map_id+2'd1;
                else map_id <= map_id==0 ? 2'd2 : map_id-2'd1;
            end
            if (mute_key) sound_on<=!sound_on;
        end
    end
    wire done, ate, live, tick;
    wire start_round=enter_key && state==1;
    game_fsm session(clk,reset,enter_key,enter_key,enter_key,done,state);
    game_tick #(TICK_DIV) cadence(clk,reset,state==2 && live,tick);
    wire [9:0] display_addr,head1,head2,food,score1,score2;
    wire [1:0] food_kind,winner;
    wire [2:0] inset;
    wire body1,body2,food_valid,boosted1,boosted2;
    game_engine engine(
        .clk(clk),.reset(reset),.start_round(start_round),.tick(tick),.map_id(map_id),
        .key1(key1 && state==2),.key2(key2 && state==2),.dir1(direction),.dir2(direction),
        .display_addr(display_addr),.body1(body1),.body2(body2),.head1(head1),.head2(head2),
        .food(food),.food_kind(food_kind),.food_valid(food_valid),.score1(score1),.score2(score2),
        .inset(inset),.boosted1(boosted1),.boosted2(boosted2),.done(done),.winner(winner),
        .ate(ate),.live(live));
    wire [11:0] digits1,digits2;
    score_digits decimal1(clk,score1,digits1);
    score_digits decimal2(clk,score2,digits2);
    seven_segment panel(clk,reset,digits1,digits2,AN,SEG,DP);
    wire audio_low;
    sound_ctrl sound(clk,reset,sound_on,state==2 && live && !done,ate,done && state==2,food_kind,audio_low,AUD_SD);
`ifdef PORTABLE_SIM
    assign AUD_PWM=audio_low ? 1'b0 : 1'bz;
`else
    OBUFT audio_pin(.I(1'b0),.T(!audio_low),.O(AUD_PWM));
`endif
    wire [9:0] x,y;
    wire hs,vs,active;
    vga_sync timing(clk,reset,x,y,active,hs,vs);
    vga_render screen(
        .clk(clk),.reset(reset),.x(x),.y(y),.active(active),.hs(hs),.vs(vs),
        .state(state),.winner(winner),.map_id(map_id),.sound_on(sound_on),
        .round_tick(tick),.digits1(digits1),.digits2(digits2),.inset(inset),.live(live),
        .body1(body1),.body2(body2),.head1(head1),.head2(head2),.food(food),
        .food_valid(food_valid),.food_kind(food_kind),.boost1(boosted1),.boost2(boosted2),
        .display_addr(display_addr),.rgb({VGA_R,VGA_G,VGA_B}),.hsync(VGA_HS),.vsync(VGA_VS));
endmodule
