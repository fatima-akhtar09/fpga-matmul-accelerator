// 4x4 matrix multiplier with 4 MAC units working IN PARALLEL (one per output column).
// All 4 MACs share the same A[i][k] but each uses its own column of B, so one whole
// row of C is computed at once. 4 rows x (4 multiply cycles + 1 store cycle) = 20 cycles.
module matmul4_par (
    input  wire                clk,
    input  wire                rst,
    input  wire                start,
    input  wire [8*16-1:0]     A_flat,
    input  wire [8*16-1:0]     B_flat,
    output reg  [20*16-1:0]    C_flat,
    output reg                 done,
    output reg  [15:0]         cycles
);
    localparam IDLE = 0, CLEAR = 1, RUN = 2, STORE = 3, FINISH = 4;
    reg [2:0] state;
    reg [1:0] i, k;                          // row of A, position in the sum
    integer jj;

    wire signed [7:0]  a_sel = A_flat[(i*4 + k)*8 +: 8];   // A[i][k], shared by all MACs
    wire [20*4-1:0]    acc_all;                             // the 4 accumulators

    wire mac_clear = (state == CLEAR) || (state == STORE);
    wire mac_en    = (state == RUN);

    genvar g;
    generate
        for (g = 0; g < 4; g = g + 1) begin : col         // g = column of B / C
            wire signed [7:0]  b_sel = B_flat[(k*4 + g)*8 +: 8];   // B[k][g]
            wire signed [19:0] acc;
            mac u_mac (.clk(clk), .rst(rst), .clear(mac_clear), .en(mac_en),
                       .a(a_sel), .b(b_sel), .acc(acc));
            assign acc_all[g*20 +: 20] = acc;
        end
    endgenerate

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE; done <= 0; cycles <= 0; i <= 0; k <= 0; C_flat <= 0;
        end else begin
            case (state)
                IDLE: if (start) begin
                    i <= 0; k <= 0; cycles <= 1; done <= 0; state <= CLEAR;
                end
                CLEAR: begin cycles <= cycles + 1; k <= 0; state <= RUN; end
                RUN: begin
                    cycles <= cycles + 1;
                    if (k == 3) state <= STORE; else k <= k + 1;
                end
                STORE: begin                       // store a whole row of C at once
                    cycles <= cycles + 1;
                    for (jj = 0; jj < 4; jj = jj + 1)
                        C_flat[(i*4 + jj)*20 +: 20] <= acc_all[jj*20 +: 20];
                    k <= 0;
                    if (i == 3) state <= FINISH;
                    else begin i <= i + 1; state <= RUN; end
                end
                FINISH: begin done <= 1; state <= IDLE; end
            endcase
        end
    end
endmodule
