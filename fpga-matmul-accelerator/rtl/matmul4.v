// 4x4 matrix multiplier, C = A x B, built around ONE multiply-accumulate (MAC) unit.
// Signed 8-bit inputs, signed 20-bit results. Matrices are passed "flattened":
// element (row r, column c) of A sits at bits [(r*4+c)*8 +: 8].
module matmul4 (
    input  wire                clk,
    input  wire                rst,
    input  wire                start,        // pulse 1 for one clock to begin
    input  wire [8*16-1:0]     A_flat,
    input  wire [8*16-1:0]     B_flat,
    output reg  [20*16-1:0]    C_flat,
    output reg                 done,         // goes 1 when C is ready
    output reg  [15:0]         cycles        // clock cycles used for the multiplication
);
    localparam IDLE = 0, CLEAR = 1, RUN = 2, STORE = 3, FINISH = 4;
    reg [2:0] state;
    reg [1:0] i, j, k;                       // row of A, column of B, position in the sum

    wire signed [7:0] a_sel = A_flat[(i*4 + k)*8 +: 8];   // A[i][k]
    wire signed [7:0] b_sel = B_flat[(k*4 + j)*8 +: 8];   // B[k][j]
    wire signed [19:0] acc;

    wire mac_clear = (state == CLEAR) || (state == STORE);  // restart the sum
    wire mac_en    = (state == RUN);                         // add a*b

    mac u_mac (.clk(clk), .rst(rst), .clear(mac_clear), .en(mac_en),
               .a(a_sel), .b(b_sel), .acc(acc));

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE; done <= 0; cycles <= 0;
            i <= 0; j <= 0; k <= 0; C_flat <= 0;
        end else begin
            case (state)
                IDLE: if (start) begin
                    i <= 0; j <= 0; k <= 0; cycles <= 1; done <= 0;
                    state <= CLEAR;
                end
                CLEAR: begin cycles <= cycles + 1; k <= 0; state <= RUN; end
                RUN: begin
                    cycles <= cycles + 1;
                    if (k == 3) state <= STORE; else k <= k + 1;
                end
                STORE: begin                       // acc now holds the finished sum
                    cycles <= cycles + 1;
                    C_flat[(i*4 + j)*20 +: 20] <= acc;
                    k <= 0;
                    if (i == 3 && j == 3) state <= FINISH;
                    else begin
                        if (j == 3) begin j <= 0; i <= i + 1; end
                        else j <= j + 1;
                        state <= RUN;
                    end
                end
                FINISH: begin done <= 1; state <= IDLE; end
            endcase
        end
    end
endmodule
