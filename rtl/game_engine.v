// tick is a one-clock enable at 12 Hz. Slow and boosted snakes share each
// transaction so both collisions are resolved against the same board snapshot.
module game_engine #(parameter FIRST_SHRINK=1440, SHRINK_PERIOD=180, BOOST_TICKS=36) (
    input clk, reset, start_round, tick, input [1:0] map_id,
    input key1, key2, input [1:0] dir1, dir2,
    input [9:0] display_addr, output body1, body2,
    output [9:0] head1, head2, output reg [9:0] food,
    output reg [1:0] food_kind, output reg food_valid,
    output reg [9:0] score1, score2, output reg [2:0] inset,
    output boosted1, boosted2, output reg done, output reg [1:0] winner,
    output reg ate, output reg live
);
    localparam HOLD=0, CLEAR=1, SEED=2, PICK=3, SEARCH=4, READY=5,
               DROP=6, PLACE=7, FINISHED=8;
    reg [3:0] phase;
    reg [9:0] clear_addr, tries, candidate;
    reg [1:0] seed_index;
    reg [15:0] lfsr;
    reg slow_slot;
    reg [15:0] shrink_count;
    reg [5:0] boost1, boost2;
    reg [9:0] growth1, growth2;
    reg moved1, moved2, popped1, popped2, replace_food;
    reg [9:0] dest1, dest2;

    assign boosted1 = boost1 != 0;
    assign boosted2 = boost2 != 0;
    wire move1 = slow_slot || boosted1;
    wire move2 = slow_slot || boosted2;
    wire shrink_now = shrink_count == 1 && inset < 4;
    wire [2:0] bounds = shrink_now ? inset+3'd1 : inset;
    wire [1:0] hdir1, hdir2;
    wire [9:0] next1, next2, tail1, tail2;
    next_cell n1(head1, hdir1, bounds, map_id, next1);
    next_cell n2(head2, hdir2, bounds, map_id, next2);
    wire [9:0] target1 = move1 ? next1 : head1;
    wire [9:0] target2 = move2 ? next2 : head2;
    wire outside1, outside2, wall1, wall2, food_out;
    arena_cell current1(head1, map_id, bounds, outside1, );
    arena_cell current2(head2, map_id, bounds, outside2, );
    arena_cell target_wall1(target1, map_id, bounds, , wall1);
    arena_cell target_wall2(target2, map_id, bounds, , wall2);
    arena_cell food_bounds(food, map_id, bounds, food_out, );
    wire eat1 = move1 && food_valid && !food_out && target1 == food;
    wire eat2 = move2 && food_valid && !food_out && target2 == food;
    wire [1:0] reward = (food_kind == 0) ? 1 : (food_kind == 1) ? 3 : 0;
    wire [1:0] add1 = eat1 ? reward : 0;
    wire [1:0] add2 = eat2 ? reward : 0;
    wire vacate1 = move1 && growth1 == 0 && add1 == 0;
    wire vacate2 = move2 && growth2 == 0 && add2 == 0;
    wire search_mode = phase == SEARCH;
    wire [9:0] probe1 = search_mode ? candidate : target1;
    wire hit11, hit12, hit21, hit22;
    wire init_body = reset || start_round;
    snake_body #(.START_HEAD({5'd7,5'd7}),.START_DIR(1)) p1 (
        clk, init_body, phase==CLEAR, clear_addr, phase==SEED, seed_index,
        phase==DROP && popped1, phase==PLACE && moved1, dest1,
        probe1, target2, display_addr, hit11, hit12, body1, head1, tail1);
    snake_body #(.START_HEAD({5'd16,5'd24}),.START_DIR(3)) p2 (
        clk, init_body, phase==CLEAR, clear_addr, phase==SEED, seed_index,
        phase==DROP && popped2, phase==PLACE && moved2, dest2,
        probe1, target2, display_addr, hit21, hit22, body2, head2, tail2);

    wire heads_clash = target1 == target2 ||
                      (move1 && move2 && target1 == head2 && target2 == head1);
    wire dead1 = outside1 || heads_clash || (move1 &&
        (wall1 || (hit11 && !(vacate1 && target1==tail1)) ||
                  (hit21 && !(vacate2 && target1==tail2))));
    wire dead2 = outside2 || heads_clash || (move2 &&
        (wall2 || (hit12 && !(vacate1 && target2==tail1)) ||
                  (hit22 && !(vacate2 && target2==tail2))));
    wire transaction = phase==READY && tick;
    turn_buffer #(1) d1(clk,init_body,key1,dir1,transaction && move1,hdir1);
    turn_buffer #(3) d2(clk,init_body,key2,dir2,transaction && move2,hdir2);
    wire candidate_out, candidate_wall;
    arena_cell spawn_area(candidate, map_id, inset, candidate_out, candidate_wall);
    wire [1:0] by_score = score1 > score2 ? 1 : score2 > score1 ? 2 : 0;

    always @(posedge clk) begin
        if (reset) lfsr <= 16'hace1;
        else lfsr <= {lfsr[14:0],lfsr[15]^lfsr[13]^lfsr[12]^lfsr[10]};
    end

    always @(posedge clk) begin
        ate <= 0;
        if (reset || start_round) begin
            phase <= start_round && !reset ? CLEAR : HOLD;
            clear_addr <= 0;
            seed_index <= 0;
            inset <= 0;
            shrink_count <= FIRST_SHRINK;
            score1 <= 0;
            score2 <= 0;
            growth1 <= 0;
            growth2 <= 0;
            boost1 <= 0;
            boost2 <= 0;
            food <= 0;
            food_kind <= 0;
            food_valid <= 0;
            slow_slot <= 0;
            done <= 0;
            live <= 0;
            winner <= 0;
        end else case (phase)
            CLEAR: begin
                clear_addr <= clear_addr + 1'b1;
                if (clear_addr == 1023) phase <= SEED;
            end
            SEED: begin
                seed_index <= seed_index + 1'b1;
                if (seed_index == 2) begin
                    live <= 1;
                    phase <= PICK;
                end
            end
            PICK: begin
                // Random starting cell, then a bounded scan that visits every
                // address (odd stride modulo 1024). First item is an apple.
                candidate <= lfsr[9:0];
                tries <= 0;
                if (score1==0 && score2==0) food_kind <= 0;
                else if (lfsr[15:13]==7) food_kind <= 2;
                else if (lfsr[15:13]>=5) food_kind <= 1;
                else food_kind <= 0;
                phase <= SEARCH;
            end
            SEARCH: begin
                if (!candidate_out && !candidate_wall && !hit11 && !hit21) begin
                    food <= candidate;
                    food_valid <= 1;
                    phase <= READY;
                end else if (tries == 1023) begin
                    winner <= by_score;
                    done <= 1;
                    phase <= FINISHED;
                end else begin
                    candidate <= candidate + 10'd37;
                    tries <= tries + 1'b1;
                end
            end
            READY: if (tick) begin
                slow_slot <= !slow_slot;
                if (inset < 4) begin
                    if (shrink_now) begin
                        inset <= bounds;
                        shrink_count <= SHRINK_PERIOD;
                    end else shrink_count <= shrink_count - 1'b1;
                end
                if (dead1 || dead2) begin
                    winner <= dead1 && dead2 ? by_score : dead1 ? 2 : 1;
                    done <= 1;
                    phase <= FINISHED;
                end else begin
                    if (boosted1) boost1 <= boost1 - 1'b1;
                    if (boosted2) boost2 <= boost2 - 1'b1;
                    if (eat1 && food_kind==2) boost1 <= BOOST_TICKS;
                    if (eat2 && food_kind==2) boost2 <= BOOST_TICKS;
                    moved1 <= move1;
                    moved2 <= move2;
                    popped1 <= vacate1;
                    popped2 <= vacate2;
                    dest1 <= target1;
                    dest2 <= target2;
                    if (move1 && !vacate1) growth1 <= growth1+add1-1'b1;
                    if (move2 && !vacate2) growth2 <= growth2+add2-1'b1;
                    score1 <= score1+add1;
                    score2 <= score2+add2;
                    ate <= eat1 || eat2;
                    replace_food <= eat1 || eat2 || food_out;
                    if (eat1 || eat2 || food_out) food_valid <= 0;
                    phase <= DROP;
                end
            end
            DROP: phase <= PLACE;
            PLACE: phase <= replace_food ? PICK : READY;
            default: ; // HOLD until start; FINISHED until the next round.
        endcase
    end
endmodule
