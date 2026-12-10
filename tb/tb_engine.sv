`timescale 1ns/1ps
module tb_engine;
    reg [1:0] map_id=0;
    reg clk=0, reset=0,start=0,tick=0,k1=0,k2=0;
    reg [1:0] d1=0,d2=0;
    reg [9:0] pixel=0;
    wire b1,b2,valid,fast1,fast2,done,ate,live;
    wire [9:0] h1,h2,food,s1,s2;
    wire [1:0] kind,winner;
    wire [2:0] inset;
    game_engine dut(clk,reset,start,tick,map_id,k1,k2,d1,d2,pixel,b1,b2,
        h1,h2,food,kind,valid,s1,s2,inset,fast1,fast2,done,winner,ate,live);
    always #5 clk=!clk;
    function [9:0] xy(input integer x,y);
        xy=y*32+x;
    endfunction
    task check(input logic ok,input string label);
        if (ok!==1'b1) $fatal(1,"%s: h1=%d h2=%d phase=%d",label,h1,h2,dut.phase);
    endtask
    task fresh;
        begin
            @(negedge clk); start=1;
            @(negedge clk); start=0;
            wait(dut.phase==dut.READY); @(negedge clk);
            check(valid && !done && live,"round starts with food");
            check(!dut.p1.occupied[food] && !dut.p2.occupied[food],"free initial spawn");
        end
    endtask
    task base_tick;
        begin
            tick=1; @(negedge clk); tick=0;
            wait(dut.phase==dut.READY || done); @(negedge clk);
        end
    endtask
    task both_step;
        begin
            if (!dut.slow_slot) base_tick;
            if (!done) base_tick;
        end
    endtask
    task put_food(input [9:0] pos,input [1:0] which);
        begin dut.food=pos; dut.food_kind=which; dut.food_valid=1; end
    endtask
    task length_is(input integer want1,want2);
        integer i,n1,n2;
        begin
            n1=0; n2=0;
            for(i=0;i<1024;i=i+1) begin
                n1=n1+dut.p1.occupied[i]; n2=n2+dut.p2.occupied[i];
            end
            check(n1==want1 && n2==want2,"length from occupied cells");
        end
    endtask
    // Inject legal tail -> neck -> head fixtures between moves. Gameplay is
    // then exercised through the same tick and input ports as the FPGA top.
    task layout(input [9:0] a,b,c,d,e,f,input [1:0] dir_a,dir_b);
        integer i;
        begin
            fresh;
            for(i=0;i<1024;i=i+1) begin dut.p1.occupied[i]=0; dut.p2.occupied[i]=0; end
            dut.p1.occupied[a]=1;dut.p1.occupied[b]=1;dut.p1.occupied[c]=1;
            dut.p2.occupied[d]=1;dut.p2.occupied[e]=1;dut.p2.occupied[f]=1;
            dut.p1.trail[0]=a;dut.p1.trail[1]=b;dut.p1.trail[2]=c;
            dut.p2.trail[0]=d;dut.p2.trail[1]=e;dut.p2.trail[2]=f;
            dut.p1.head=c;dut.p2.head=f;
            dut.d1.last_dir=dir_a;dut.d2.last_dir=dir_b;
            put_food(xy(15,19),0);
        end
    endtask
    task enter_p1(input [1:0] dir);
        begin k1=1;d1=dir;@(negedge clk);k1=0;end
    endtask
    integer i;
    reg [9:0] old1,old2;
    initial begin
        reset=1; repeat(3) @(negedge clk);reset=0;
        fresh; length_is(3,3);
        put_food(xy(8,7),0);both_step;length_is(4,3);
        check(h1==xy(8,7) && s1==1 && s2==0,"P1 apple");
        put_food(xy(22,16),1);both_step;length_is(4,4);
        check(s2==3 && dut.growth2==2,"P2 bonus awarded once");
        put_food(xy(15,19),0);both_step;both_step;length_is(4,6);
        $display("PASS apple, bonus, deferred growth, separate scores and respawn");

        fresh;put_food(xy(8,7),2);both_step;
        check(fast1 && !fast2 && s1==0,"speed food for eater only");
        put_food(xy(15,19),0);
        for(i=0;i<36;i=i+1) begin
            old1=h1;old2=h2;base_tick;
            check(h1!=old1 && ((h2!=old2)==(i%2==1)),"independent speeds");
            check(fast1==(i<35),"three-second speed duration");
        end
        old1=h1;base_tick;check(h1==old1,"speed restored");
        $display("PASS 36 boosted ticks and return to six moves per second");

        fresh;put_food(xy(15,19),0);
        enter_p1(3);both_step;check(h1==xy(8,7),"reverse ignored");
        enter_p1(0);enter_p1(3);both_step;check(h1==xy(8,6),"one turn per move");
        layout(xy(29,5),xy(30,5),xy(31,5),xy(2,17),xy(1,17),xy(0,17),1,3);
        both_step;check(h1==xy(0,5) && h2==xy(31,17),"horizontal wrap");
        layout(xy(7,2),xy(7,1),xy(7,0),xy(24,21),xy(24,22),xy(24,23),0,2);
        both_step;check(h1==xy(7,23) && h2==xy(24,0),"vertical wrap");
        $display("PASS reverse protection, buffered turns and four open edges");

        layout(xy(4,6),xy(5,6),xy(6,6),xy(7,5),xy(7,6),xy(7,7),1,2);
        dut.score1=8;both_step;check(done && winner==2,"P1 hits P2 despite leading score");
        layout(xy(7,5),xy(7,6),xy(7,7),xy(4,6),xy(5,6),xy(6,6),2,1);
        both_step;check(done && winner==1,"P2 hits P1");
        fresh;put_food(xy(8,7),1);both_step;put_food(xy(15,19),0);
        enter_p1(2);both_step;enter_p1(3);both_step;enter_p1(0);both_step;
        check(done && winner==2,"self collision after bonus growth");
        $display("PASS both opponent-body directions and self collision");

        layout(xy(3,6),xy(4,6),xy(5,6),xy(9,6),xy(8,6),xy(7,6),1,3);
        both_step;check(done && winner==0,"equal-score head clash is draw");
        layout(xy(3,6),xy(4,6),xy(5,6),xy(9,6),xy(8,6),xy(7,6),1,3);
        dut.score1=4;put_food(xy(6,6),1);
        both_step;check(winner==1 && s1==4 && s2==0,"score tiebreak before shared apple");
        layout(xy(3,6),xy(4,6),xy(5,6),xy(8,6),xy(7,6),xy(6,6),1,3);
        dut.score2=2;both_step;check(done && winner==2,"heads exchange cells");
        layout(xy(3,6),xy(4,6),xy(5,6),xy(8,6),xy(7,6),xy(6,6),1,3);
        dut.boost1=1;base_tick;check(done && winner==0,"clash with stationary head");
        $display("PASS head clashes, head swap, stationary head and tiebreaks");

        layout(xy(4,6),xy(5,6),xy(6,6),xy(7,6),xy(7,7),xy(7,8),1,2);
        both_step;check(!done && h1==xy(7,6),"enter a vacating opponent tail");
        check(dut.p1.occupied[xy(7,6)] && !dut.p2.occupied[xy(7,6)],"tail ownership changed");
        layout(xy(4,6),xy(5,6),xy(6,6),xy(7,6),xy(7,7),xy(7,8),1,2);
        put_food(xy(7,9),0);both_step;check(done && winner==2,"growing tail still solid");
        $display("PASS moving versus growing tail");

        map_id=1;layout(xy(8,10),xy(9,10),xy(10,10),xy(24,21),xy(24,22),xy(24,23),1,2);
        both_step;check(done && winner==2,"pillar is solid");
        fresh;put_food(xy(0,1),0);
        for(i=0;i<1439;i=i+1) base_tick;
        check(!done && inset==0,"full field before 120 seconds");
        base_tick;check(!done && inset==1 && valid && food[4:0]>0,"shrink and respawn at 120s");
        put_food(xy(15,19),0);
        repeat(180) base_tick;check(inset==2,"next ring at 135 seconds");
        layout(xy(3,5),xy(2,5),xy(1,5),xy(28,17),xy(29,17),xy(30,17),3,1);
        dut.inset=1;both_step;check(h1==xy(30,5) && h2==xy(1,17),"wrap along reduced bounds");
        layout(xy(2,5),xy(1,5),xy(0,5),xy(20,17),xy(21,17),xy(22,17),3,1);
        dut.shrink_count=1;base_tick;check(done && winner==2,"head caught by closing ring");
        $display("PASS pillar, shrink schedule, relocated food and inner wrap");

        fresh;
        // Exercise the food search at near exhaustion: one free cell only.
        for(i=0;i<1024;i=i+1) dut.p1.occupied[i]=1;
        dut.inset=1;
        dut.p1.occupied[xy(0,7)]=0;   // closed ring
        dut.p1.occupied[xy(11,10)]=0; // Pillars wall
        dut.p1.occupied[xy(7,26)]=0;  // outside physical grid
        dut.p1.occupied[xy(14,12)]=0;
        dut.food_valid=0;dut.phase=dut.PICK;
        wait(valid);@(negedge clk);check(food==xy(14,12),"last legal spawn found");
        dut.p1.occupied[food]=1;dut.phase=dut.PICK;dut.food_valid=0;
        wait(done);@(negedge clk);check(winner==0,"full board ends without deadlock");
        fresh;length_is(3,3);check(s1==0 && s2==0 && inset==0,"replay clears state");
        $display("PASS exhaustive food search, full board and clean replay");
        $finish;
    end
    initial begin #15000000; $fatal(1,"engine timeout"); end
endmodule
