`timescale 1ns/1ps
module tb_display;
    reg clk=0,reset=1;
    always #5 clk=!clk;
    reg [9:0] number=1023;
    wire [11:0] digits;
    wire [7:0] an;
    wire [6:0] seg;
    wire dp;
    score_digits conv(clk,number,digits);
    seven_segment panel(clk,reset,12'h123,12'h456,an,seg,dp);
    wire [9:0] x,y,addr;
    wire active,hs,vs;
    vga_sync timing(clk,reset,x,y,active,hs,vs);
    reg [1:0] state=0;
    wire [11:0] color;
    wire ho,vo;
    wire [4:0] cx=addr[4:0], cy=addr[9:5];
    // A deterministic game scene for pixel checks and optional frame capture.
    wire s1=(cy==8 && cx>=5 && cx<=11)||(cx==5 && cy>=9 && cy<=11);
    wire s2=(cy==14 && cx>=19 && cx<=23)||(cx==23 && cy>=12 && cy<=13);
    vga_render draw(clk,reset,x,y,active,hs,vs,state,2'd1,{1'b0,state==1},1'b1,
        12'h007,12'h004,3'd0,1'b1,s1,s2,{5'd8,5'd11},{5'd14,5'd19},
        {5'd10,5'd15},1'b1,2'd0,1'b0,1'b0,addr,color,ho,vo,1'b0);
    reg [9:0] x1,y1,x2,y2;
    always @(posedge clk) begin
        x1<=x;y1<=y;x2<=x1;y2<=y1;
    end
    task check(input logic ok,input string message);
        if(ok!==1'b1) $fatal(1,"%s at (%d,%d) rgb %h",message,x2,y2,color);
    endtask
    integer f,hs_count,vs_count,pixels,samples,i;
    reg [6:0] expected_seg[0:7];
    task frame(input [1:0] scene,input string filename);
        begin
            state=scene;
            @(negedge clk);while(x2!=799 || y2!=524) @(negedge clk);
            f=0;
            if($test$plusargs("frames")) begin
                f=$fopen(filename,"wb");check(f!=0,"open frame");
                $fwrite(f,"P6\n640 480\n255\n");
            end
            hs_count=0;vs_count=0;pixels=0;
            for(samples=0;samples<800*525;samples=samples+1) begin
                @(negedge clk);
                check(ho==!(x2>=656 && x2<752) && vo==!(y2>=490 && y2<492),"registered VGA sync");
                if(!ho) hs_count=hs_count+1;
                if(!vo) vs_count=vs_count+1;
                if(x2>=640 || y2>=480) check(color==0,"black blanking");
                else begin
                    pixels=pixels+1;
                    if(f) $fwrite(f,"%c%c%c",{2{color[11:8]}},{2{color[7:4]}},{2{color[3:0]}});
                    if(scene==2 && x2==64+11*16+3 && y2==48+8*16+5) check(color==12'hffd,"head eye");
                    if(scene==2 && x2==64+15*16+6 && y2==48+10*16+8) check(color==12'he31,"red apple");
                    if(scene==2 && x2==64+19*16+8 && y2==48+14*16+8) check(color==12'hd45,"P2 head");
                    if(scene==0 && x2==136 && y2==158) check(color==12'hffd,"title glyph");
                end
            end
            check(pixels==640*480 && hs_count==96*525 && vs_count==2*800,"full frame timing");
            if(f) $fclose(f);
        end
    endtask
    initial begin
        repeat(3) @(negedge clk);reset=0;
        for(i=0;i<1000;i=i+1) begin
            number=i;@(negedge clk);
            check((digits[11:8]*100+digits[7:4]*10+digits[3:0])==i,"binary to decimal");
        end
        expected_seg[0]=7'h02;expected_seg[1]=7'h12;expected_seg[2]=7'h19;
        expected_seg[3]=0;expected_seg[4]=0;
        expected_seg[5]=7'h30;expected_seg[6]=7'h24;expected_seg[7]=7'h79;
        for(i=0;i<8;i=i+1) begin
            panel.scan=i<<12;#1;
            if(i==3 || i==4) check(an==8'hff,"center blank");
            else check(an==((~(1<<i))&255) && seg==expected_seg[i] && dp,"score digit position");
        end
        frame(0,"menu.ppm");
        if($test$plusargs("frames")) frame(1,"maps.ppm");
        frame(2,"play.ppm");
        if($test$plusargs("frames")) frame(3,"result.ppm");
        $display("PASS decimal scores, physical digit order, visible game pixels and 800x525 VGA timing");
        $finish;
    end
    initial begin #60000000; $fatal(1,"display timeout"); end
endmodule
