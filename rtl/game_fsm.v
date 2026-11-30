module game_fsm (
    input wire clk,
    input wire reset,
    input wire start,
    input wire select_map,
    input wire map_confirm,
    input wire game_end,

    output reg [1:0] game_state
);

    // Game states
    localparam MENU       = 2'b00;
    localparam MAP_SELECT = 2'b01;
    localparam PLAYING    = 2'b10;
    localparam GAME_OVER  = 2'b11;

    reg [1:0] next_state;

    // Sequential logic: update current state
always @(posedge clk) begin
    if (reset)
        game_state <= MENU;
    else
        game_state <= next_state;
end

// Combinational logic: determine next state
always @(*) begin
    next_state = game_state;

    case (game_state)
        MENU: begin
            if (select_map)
                next_state = MAP_SELECT;
        end

        MAP_SELECT: begin
            if (map_confirm)
                next_state = PLAYING;
        end

        PLAYING: begin
            if (game_end)
                next_state = GAME_OVER;
        end

        GAME_OVER: begin
            if (start)
                next_state = MENU;
        end

        default:
            next_state = MENU;
    endcase
end

endmodule