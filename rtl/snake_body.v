// One occupancy map and one circular queue per snake. A transaction erases
// both vacating tails before either new head is drawn, even at wrap-around.
module snake_body #(parameter [9:0] START_HEAD=10'd231,
                    parameter [1:0] START_DIR=2'd1) (
    input clk, input init, input clearing, input [9:0] clear_addr,
    input seeding, input [1:0] seed_index, input pop, input push,
    input [9:0] new_head, input [9:0] probe1, probe2, display_addr,
    output at1, at2, visible, output reg [9:0] head, output [9:0] tail
);
    (* ram_style="distributed" *) reg occupied [0:1023];
    (* ram_style="distributed" *) reg [9:0] trail [0:1023];
    reg [9:0] front, next_write;
    wire [9:0] offset = 10'd2 - seed_index;
    wire [9:0] seed_addr = START_DIR == 1 ? START_HEAD-offset : START_HEAD+offset;
    wire [9:0] insert_addr = seeding ? seed_addr : new_head;
    assign tail = trail[front];
    assign at1 = occupied[probe1];
    assign at2 = occupied[probe2];
    assign visible = occupied[display_addr];

    // Single write port per memory; initialisation takes 1024 clock cycles.
    wire write_occ = clearing || seeding || pop || push;
    wire [9:0] occ_addr = clearing ? clear_addr : pop ? tail : insert_addr;
    always @(posedge clk) begin
        if (write_occ) occupied[occ_addr] <= seeding || push;
        if (seeding || push) trail[next_write] <= insert_addr;
        if (init) begin
            head <= START_HEAD;
            front <= 0;
            next_write <= 0;
        end else begin
            if (pop) front <= front + 1'b1;
            if (seeding || push) next_write <= next_write + 1'b1;
            if (push) head <= new_head;
        end
    end
endmodule

module turn_buffer #(parameter [1:0] START_DIR=1) (
    input clk, reset, request, input [1:0] key_dir, input step,
    output [1:0] heading
);
    reg [1:0] last_dir, queued;
    reg pending;
    // A legal turn changes axis. One turn may be queued per actual move.
    wire accept_turn = request && !pending && key_dir[0] != last_dir[0];
    assign heading = pending ? queued : accept_turn ? key_dir : last_dir;
    always @(posedge clk) begin
        if (reset) begin
            last_dir <= START_DIR;
            pending <= 0;
            queued <= START_DIR;
        end else if (step) begin
            last_dir <= heading;
            pending <= 0;
        end else if (accept_turn) begin
            queued <= key_dir;
            pending <= 1;
        end
    end
endmodule
