
`timescale 1ns / 1ps

module tb_game_fsm;

    reg clk = 0;
    reg reset = 0;
    reg start = 0;
    reg select_map = 0;
    reg map_confirm = 0;
    reg game_end = 0;

    wire [1:0] game_state;

    // Game states
    localparam MENU       = 2'b00;
    localparam MAP_SELECT = 2'b01;
    localparam PLAYING    = 2'b10;
    localparam GAME_OVER  = 2'b11;

    integer pass_count = 0;
    integer fail_count = 0;

    // Connect to game_fsm
    game_fsm uut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .select_map(select_map),
        .map_confirm(map_confirm),
        .game_end(game_end),
        .game_state(game_state)
    );

    // Clock period = 10 ns
    always #5 clk = ~clk;

    // Task: Check expected state
    task check_state;
        input [1:0] expected;
        input [8*40-1:0] test_name;
        begin
            if (game_state === expected) begin
                $display("PASS: %0s | State = %b",
                         test_name, game_state);
                pass_count = pass_count + 1;
            end
            else begin
                $display("FAIL: %0s | Expected = %b, Got = %b",
                         test_name, expected, game_state);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin

        $dumpfile("game_fsm.vcd");
        $dumpvars(0, tb_game_fsm);

        $display("========================================");
        $display("       GAME FSM TESTBENCH");
        $display("========================================");

        // Test 1: Reset -> MENU
        @(negedge clk);
        reset = 1;

        @(posedge clk);
        #1;
        check_state(MENU, "Reset to MENU");

        @(negedge clk);
        reset = 0;

        // Test 2: Stay in MENU without input
        @(posedge clk);
        #1;
        check_state(MENU, "Stay in MENU");

        // Test 3: MENU -> MAP_SELECT
        @(negedge clk);
        select_map = 1;

        @(posedge clk);
        #1;
        check_state(MAP_SELECT, "MENU to MAP_SELECT");

        @(negedge clk);
        select_map = 0;

        // Test 4: Stay in MAP_SELECT
        @(posedge clk);
        #1;
        check_state(MAP_SELECT, "Stay in MAP_SELECT");

        // Test 5: MAP_SELECT -> PLAYING
        @(negedge clk);
        map_confirm = 1;

        @(posedge clk);
        #1;
        check_state(PLAYING, "MAP_SELECT to PLAYING");

        @(negedge clk);
        map_confirm = 0;

        // Test 6: Stay in PLAYING without collision
        @(posedge clk);
        #1;
        check_state(PLAYING, "Stay in PLAYING");

        // Test 7: PLAYING -> GAME_OVER
        @(negedge clk);
        game_end = 1;

        @(posedge clk);
        #1;
        check_state(GAME_OVER, "PLAYING to GAME_OVER");

        @(negedge clk);
        game_end = 0;

        // Test 8: GAME_OVER -> MENU
        @(negedge clk);
        start = 1;

        @(posedge clk);
        #1;
        check_state(MENU, "GAME_OVER to MENU");

        @(negedge clk);
        start = 0;

        // Test 9: Reset during PLAYING
        @(negedge clk);
        select_map = 1;

        @(posedge clk);
        #1;

        @(negedge clk);
        select_map = 0;
        map_confirm = 1;

        @(posedge clk);
        #1;
        check_state(PLAYING, "Enter PLAYING again");

        @(negedge clk);
        map_confirm = 0;
        reset = 1;

        @(posedge clk);
        #1;
        check_state(MENU, "Reset during PLAYING");

        @(negedge clk);
        reset = 0;

        // Test Summary
        $display("========================================");
        $display("       TEST SUMMARY");
        $display("========================================");
        $display("PASS = %0d", pass_count);
        $display("FAIL = %0d", fail_count);

        if (fail_count == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("SOME TESTS FAILED!");

        $display("========================================");

        $finish;
    end

endmodule