// ขอบวงกลมบนสนาม 32 x 24 จุดกึ่งกลางอยู่ที่ (15.5, 11.5)
// distance คือระยะจากแถวหรือคอลัมน์กลาง โดยนับคู่กลางเป็น 0
module circle_extent(
    input  [4:0] distance,
    output reg [4:0] extent
);
    always @* begin
        case (distance)
            0, 1, 2: extent = 11;
            3, 4, 5: extent = 10;
            6:       extent = 9;
            7, 8:    extent = 8;
            9:       extent = 6;
            10:      extent = 5;
            11:      extent = 2;
            default: extent = 0;
        endcase
    end
endmodule

// หาขอบซ้าย/ขวาของแถวปัจจุบัน และขอบบน/ล่างของคอลัมน์ปัจจุบัน
module arena_limits(
    input  [9:0] addr,
    input  [1:0] map_id,
    input  [2:0] inset,
    output [4:0] left, right, top, bottom
);
    wire [4:0] x = addr[4:0];
    wire [4:0] y = addr[9:5];
    wire [4:0] dx = (x < 16) ? 5'd15 - x : x - 5'd16;
    wire [4:0] dy = (y < 12) ? 5'd11 - y : y - 5'd12;

    wire [4:0] half_width, half_height;
    circle_extent row_width(dy, half_width);
    circle_extent col_height(dx, half_height);

    wire [4:0] margin = {2'b00, inset};
    wire [4:0] ring_left = 5'd15 - half_width;
    wire [4:0] ring_top  = 5'd11 - half_height;

    // ตอนสนามหด ให้ใช้ขอบที่อยู่ใกล้กลางสนามกว่า
    assign left = (map_id == 2 && ring_left > margin) ? ring_left : margin;
    assign top  = (map_id == 2 && ring_top  > margin) ? ring_top  : margin;
    assign right  = 5'd31 - left;
    assign bottom = 5'd23 - top;
endmodule

module arena_cell(
    input  [9:0] addr,
    input  [1:0] map_id,
    input  [2:0] inset,
    output outside,
    output wall
);
    wire [4:0] x = addr[4:0];
    wire [4:0] y = addr[9:5];
    wire [4:0] left, right, top, bottom;
    arena_limits limits(addr, map_id, inset, left, right, top, bottom);

    assign outside = x < left || x > right || y < top || y > bottom;

    // แมพ 2 (Pillars) มีเสา ส่วนแมพ 3 (Ring) ตรงกลางโล่ง
    assign wall = (map_id == 2'd1) &&
                  (x == 11 || x == 20) && y >= 9 && y <= 14;
endmodule

module next_cell(
    input  [9:0] head,
    input  [1:0] dir,
    input  [2:0] inset,
    input  [1:0] map_id,
    output reg [9:0] dest
);
    wire [4:0] x = head[4:0];
    wire [4:0] y = head[9:5];
    wire [4:0] left, right, top, bottom;
    arena_limits limits(head, map_id, inset, left, right, top, bottom);

    always @* begin
        dest = head;
        case (dir)
            2'd0: dest[9:5] = (y == top)    ? bottom : y - 5'd1;
            2'd1: dest[4:0] = (x == right)  ? left   : x + 5'd1;
            2'd2: dest[9:5] = (y == bottom) ? top    : y + 5'd1;
            2'd3: dest[4:0] = (x == left)   ? right  : x - 5'd1;
        endcase
    end
endmodule