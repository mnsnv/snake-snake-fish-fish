// 32 x 24 cells of 16 pixels. Two video pipeline stages delay RGB and sync
// equally. A reusable glyph ROM draws each menu and the live scoreboard.
module vga_render(
    input clk, reset, input [9:0] x,y, input active,hs,vs,
    input [1:0] state, winner, input [1:0] map_id, input sound_on,
    input [11:0] digits1, digits2, input [2:0] inset,
    input live, body1, body2, input [9:0] head1,head2,food,
    input food_valid, input [1:0] food_kind, input boost1,boost2,
    output [9:0] display_addr, output reg [11:0] rgb, output reg hsync,vsync, input round_tick
);
    localparam MENU=0, MAP_SELECT=1, PLAYING=2, GAME_OVER=3;
    localparam NIGHT=12'h123, PANEL=12'h143, MILK=12'hffd, MINT=12'hbf6,
               BLUE=12'h55e, CORAL=12'hd45, GOLD=12'hfd3;
    wire [9:0] dx=x-64, dy=y-48;
    assign display_addr={dy[8:4],dx[8:4]};
    wire [4:0] cx=display_addr[4:0], cy=display_addr[9:5];
    wire [3:0] u=x[3:0], v=y[3:0];
    wire field=x>=64 && x<576 && y>=48 && y<432;
    wire outside, wall;
    arena_cell map_pixel(display_addr,map_id,inset,outside,wall);
    wire eyes=(v>=4 && v<=6) && ((u>=3 && u<=5) || (u>=10 && u<=12));
    wire snake_tile=u!=0 && v!=0;
    wire apple_body=(v>=5 && v<=11 && u>=3 && u<=12) ||
                    (v>=3 && v<=12 && ((u>=4 && u<=6)||(u>=9 && u<=11))) ||
                    (v>=6 && v<=10 && u>=2 && u<=13) || (v==12 && u>=5 && u<=10);
    wire leaf=v>=1 && v<=3 && u+v>=11 && u+v<=14 && u>=8;
    wire star=(v>=2 && v<=12 && u>=7 && u<=8) ||
              (v>=5 && v<=7 && u>=2 && u<=13) ||
              (v>=7 && v<=10 && u>=4 && u<=11) ||
              (v>=10 && v<=12 && ((u>=3 && u<=5)||(u>=10 && u<=12)));
    wire bolt=(v>=2 && v<=7 && u+v>=10 && u+v<=14) ||
              (v>=7 && v<=8 && u>=4 && u<=11) ||
              (v>=9 && v<=13 && u+v>=16 && u+v<=19);
    wire preview=state==MENU || state==MAP_SELECT;
    wire p1=preview ? cy==2 && cx>=2 && cx<=7 : live && body1;
    wire p2=preview ? cy==21 && cx>=24 && cx<=29 : live && body2;
    wire p1head=preview ? cx==7 : display_addr==head1;
    wire p2head=preview ? cx==24 : display_addr==head2;
    wire overlay=state!=PLAYING;
    // Render the selected arena at four pixels per cell using the gameplay decoder.
    wire [9:0] mini_dx=x-10'd384, mini_dy=y-10'd156;
    wire [9:0] mini_addr={mini_dy[6:2],mini_dx[6:2]};
    wire mini_out,mini_wall;
    arena_cell thumbnail(mini_addr,map_id,3'd0,mini_out,mini_wall);
    reg [11:0] bg;
    always @* begin
        bg=NIGHT;
        if (field) begin
            bg=(cx[0]^cy[0]) ? 12'haD6 : 12'hbE7;
            if (!preview && outside) bg=(u==v) ? 12'h485 : 12'h354;
            else if (wall) bg=(u==0 || v==0 || v==8) ? 12'h365 : 12'h587;
            else if (p1 && snake_tile) bg=(p1head && eyes) ? MILK :
                                           boost1 && !preview && v==2 ? GOLD : BLUE;
            else if (p2 && snake_tile) bg=(p2head && eyes) ? MILK :
                                           boost2 && !preview && v==2 ? GOLD : CORAL;
            else if (!preview && food_valid && display_addr==food) case (food_kind)
                0: if (leaf) bg=12'h274; else if (apple_body)
                    bg=(u==4 && v>=6 && v<=8) ? 12'hffc : 12'he31;
                1: if (star) bg=12'hf90;
                2: if (bolt) bg=12'h15b;
                default: ;
            endcase
        end
        if (overlay && x>=100 && x<540 && y>=112 && y<371) bg=12'h475;
        if (overlay && x>=96 && x<536 && y>=108 && y<367) bg=PANEL;
        if (overlay && x>=96 && x<536 && y>=108 && y<111) bg=MINT;
        if (overlay && x>=128 && x<504 && y>=308 && y<346) bg=MINT;
        if (state==MAP_SELECT && x>=382 && x<514 && y>=154 && y<254) begin
            if (x<384 || x>=512 || y<156 || y>=252) bg=MINT;
            else if (mini_out || mini_wall) bg=12'h354;
            else bg=(mini_dx[2]^mini_dy[2]) ? 12'had6 : 12'hbe7;
        end
    end

    // All strings occupy the high bytes of a fixed-width line.
    reg [255:0] line_text;
    reg [9:0] ox,oy;
    reg [1:0] scale;
    reg [11:0] fg;
    task line;
        input [255:0] value;
        input integer count, left, top, zoom;
        input [11:0] color;
        begin
            line_text=value << ((32-count)*8);
            ox=left; oy=top; scale=zoom; fg=color;
        end
    endtask
    function [7:0] ascii_digit;
        input [3:0] digit;
        begin ascii_digit=8'h30+digit; end
    endfunction
    // Twelve game ticks per second. Keep the final reading on GAME_OVER.
    reg [3:0] subtick, min_tens, min_ones, sec_tens, sec_ones;
    always @(posedge clk) begin
        if (reset || state==MENU || state==MAP_SELECT) begin
            subtick<=0;
            {min_tens,min_ones,sec_tens,sec_ones}<=0;
        end else if (state==PLAYING && live && round_tick) begin
            if (subtick!=11) subtick<=subtick+1'b1;
            else begin
                subtick<=0;
                if ({min_tens,min_ones,sec_tens,sec_ones}!=16'h9959) begin
                    if (sec_ones!=9) sec_ones<=sec_ones+1'b1;
                    else begin
                        sec_ones<=0;
                        if (sec_tens!=5) sec_tens<=sec_tens+1'b1;
                        else begin
                            sec_tens<=0;
                            if (min_ones!=9) min_ones<=min_ones+1'b1;
                            else begin min_ones<=0; min_tens<=min_tens+1'b1; end
                        end
                    end
                end
            end
        end
    end
    wire [39:0] clock_text={ascii_digit(min_tens),ascii_digit(min_ones),8'h3a,
                            ascii_digit(sec_tens),ascii_digit(sec_ones)};
    wire [23:0] num1={ascii_digit(digits1[11:8]),ascii_digit(digits1[7:4]),ascii_digit(digits1[3:0])};
    wire [23:0] num2={ascii_digit(digits2[11:8]),ascii_digit(digits2[7:4]),ascii_digit(digits2[3:0])};
    always @* begin
        line_text=0; ox=0; oy=0; scale=0; fg=MILK;
        if (y<48) begin
            if (x<240) line({"P1 ",num1},6,64,18,1,12'hbcf);
            else if (x<412 && (state==PLAYING || state==GAME_OVER))
                line(clock_text,5,283,18,1,MINT);
            else if (x<412) line("SNAKE BATTLE",12,273,21,0,MINT);
            else line({"P2 ",num2},6,484,18,1,12'hfbb);
        end else if (y>=432) begin
            if (x<270) line("P1  W A S D",11,64,449,0,12'hbcf);
            else if (x<424) line(sound_on ? "M  SOUND ON " : "M  SOUND OFF",12,274,449,0,MILK);
            else line("P2  ARROWS",10,496,449,0,12'hfbb);
        end else if (overlay) begin
            case (state)
                MENU: begin
                    if (y<153) line("TWO PLAYER ARCADE",17,132,130,0,MINT);
                    else if (y<199) line("SNAKE SNAKE",11,132,158,2,MILK);
                    else if (y<244) line("FISH FISH",9,132,202,2,MILK);
                    else if (y<272) line("EAT APPLES. GROW YOUR SNAKE.",28,132,251,0,MINT);
                    else if (y<304) line("MAKE YOUR RIVAL HIT YOUR BODY.",30,132,274,0,MILK);
                    else line("ENTER  >  CHOOSE MAP",20,161,321,1,PANEL);
                end
                MAP_SELECT: begin
                    if (y<155) line("CHOOSE AN ARENA",15,132,130,0,MINT);
                    else if (y<212) begin
                        if (map_id==2) line("RING",4,132,165,2,MILK);
                        else if (map_id==1) line("PILLARS",7,132,165,2,MILK);
                        else line("MEADOW",6,132,165,2,MILK);
                    end else if (y<252) begin
                        if (map_id==2) line("CIRCULAR ARENA",14,132,221,0,MINT);
                        else if (map_id==1) line("TWO WALLS IN THE CENTER",23,132,221,0,MINT);
                        else line("OPEN FIELD / WRAP ALL EDGES",27,132,221,0,MINT);
                    end else if (y<304) line("LEFT / RIGHT  >  CHANGE ARENA",29,132,268,0,MILK);
                    else line("ENTER  >  PLAY",14,209,321,1,PANEL);
                end
                GAME_OVER: begin
                    if (y<155) line("ROUND OVER",10,132,130,0,MINT);
                    else if (y<215) begin
                        if (winner==1) line("P1 WINS",7,132,165,2,12'hbcf);
                        else if (winner==2) line("P2 WINS",7,132,165,2,12'hfbb);
                        else line("DRAW",4,132,165,2,MILK);
                    end else if (y<269) line({"P1 ",num1,"  /  P2 ",num2},17,132,232,1,MILK);
                    else if (y>=304) line("ENTER  >  MENU",14,209,321,1,PANEL);
                end
                default: ;
            endcase
        end
    end
    wire [9:0] tx=(x-ox)>>scale, ty=(y-oy)>>scale;
    wire text_area=x>=ox && y>=oy && tx<256 && ty<8;
    wire [4:0] char_index=tx[7:3];
    reg [7:0] ch_q;
    reg [2:0] col_q,row_q;
    reg [11:0] bg_q,fg_q;
    reg text_q,active_q,hs_q,vs_q;
    // Start and finish the single white pulse during vertical blanking.
    reg result_seen;
    reg [2:0] flash_frames;
    always @(posedge clk) begin
        if (reset || state!=GAME_OVER) begin
            result_seen<=0;
            flash_frames<=0;
        end else if (x==0 && y==480) begin
            result_seen<=1;
            if (!result_seen) flash_frames<=3'd5;
            else if (flash_frames!=0) flash_frames<=flash_frames-1'b1;
        end
    end
    wire ink;
    pixel_font font(ch_q,col_q,row_q,ink);
    always @(posedge clk) begin
        ch_q<=line_text[255-(char_index*8) -: 8];
        col_q<=tx[2:0]; row_q<=ty[2:0]; text_q<=text_area;
        active_q<=active; fg_q<=fg; bg_q<=bg;
        hs_q<=hs; vs_q<=vs;
        rgb<=reset || !active_q ? 12'h000 : flash_frames!=0 ? 12'hfff : text_q && ink ? fg_q : bg_q;
        hsync<=reset ? 1'b1 : hs_q;
        vsync<=reset ? 1'b1 : vs_q;
    end
endmodule
