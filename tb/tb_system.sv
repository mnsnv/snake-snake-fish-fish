`timescale 1ns/1ps
module tb_system;
    reg clk=0,button=0,psclk=1,psdata=1;
    wire [3:0] r,g,b;
    wire hs,vs,dp,pwm,sd;
    wire [7:0] an;
    wire [6:0] seg;
    snake2p_top #(.TICK_DIV(5000),.BUTTON_FILTER(50)) dut(clk,button,psclk,psdata,
        r,g,b,hs,vs,an,seg,dp,pwm,sd);
    always #5 clk=!clk;
    task check(input logic ok,input string message);
        if(ok!==1'b1) $fatal(1,"%s",message);
    endtask
    task bit_on_wire(input val);
        begin
            psdata=val;repeat(14) @(negedge dut.clk);
            psclk=0;repeat(16) @(negedge dut.clk);
            psclk=1;repeat(16) @(negedge dut.clk);
        end
    endtask
    task send_byte(input [7:0] data,input corrupt);
        integer i;
        begin
            bit_on_wire(0);
            for(i=0;i<8;i=i+1) bit_on_wire(data[i]);
            bit_on_wire((~^data)^corrupt);
            bit_on_wire(1);
        end
    endtask
    task tap_enter;
        begin send_byte('h5a,0);send_byte('hf0,0);send_byte('h5a,0);end
    endtask
    initial begin
        wait(dut.locked); repeat(10) @(negedge dut.clk);
        check(dut.state==0,"power-on menu");
        send_byte('h5a,1);check(dut.state==0,"bad parity dropped");
        send_byte('h5a,0);send_byte('h5a,0);
        check(dut.state==1,"holding Enter cannot skip map screen");
        send_byte('hf0,0);send_byte('h5a,0);
        send_byte('he0,0);send_byte('h74,0);check(dut.map_id,"right selects Pillars");
        send_byte('he0,0);send_byte('hf0,0);send_byte('h74,0);
        send_byte('he0,0);send_byte('h74,0);check(dut.map_id==2,"right selects Ring");
        send_byte('he0,0);send_byte('hf0,0);send_byte('h74,0);
        send_byte('he0,0);send_byte('h74,0);check(dut.map_id==0,"right wraps to Meadow");
        send_byte('he0,0);send_byte('hf0,0);send_byte('h74,0);
        send_byte('h1c,0);check(dut.map_id==2,"A wraps to Ring");
        send_byte('hf0,0);send_byte('h1c,0);
        send_byte('h1c,0);check(dut.map_id==1,"A selects Pillars");
        send_byte('hf0,0);send_byte('h1c,0);
        send_byte('h1c,0);check(!dut.map_id,"A selects Meadow");
        send_byte('h23,0);check(dut.map_id,"D selects Pillars");
        send_byte('h3a,0);send_byte('h3a,0);check(!dut.sound_on,"mute autorepeat ignored");
        send_byte('hf0,0);send_byte('h3a,0);send_byte('h3a,0);
        check(dut.sound_on,"sound restored after release");
        tap_enter;wait(dut.food_valid);check(dut.state==2,"keyboard starts round");
        send_byte('h1b,0); // P1 down
        send_byte('he0,0);send_byte('h75,0); // P2 up
        wait(dut.head1==10'd263); // (7,8), first actual move
        check(dut.head2==10'd504,"two independent moves on one keyboard");
        wait(dut.head1==10'd327); // (7,10)
        send_byte('h23,0); // P1 right towards x=11 pillar
        wait(dut.state==3); @(negedge dut.clk);
        check(dut.winner==2 && sd,"pillar collision shows P2 win and audible result");
        check(pwm===1'b0 || pwm===1'bz,"open-drain signal");
        tap_enter;check(dut.state==0,"results return to menu");
        tap_enter;tap_enter;wait(dut.food_valid && !dut.done);
        check(dut.state==2 && dut.score1==0 && dut.score2==0 && dut.inset==0,"fresh rematch");
        button=1;repeat(12) @(negedge dut.clk);button=0;
        repeat(60) @(negedge dut.clk);check(dut.state==2,"button bounce filtered");
        button=1;repeat(65) @(negedge dut.clk);button=0;
        repeat(65) @(negedge dut.clk);
        check(dut.state==0 && !sd && pwm===1'bz,"BTNC resets sound and menu");
        $display("PASS physical keyboard stream through menus, map, mute, two players, result, rematch and BTNC");
        $finish;
    end
    initial begin #20000000; $fatal(1,"system timeout"); end
endmodule
