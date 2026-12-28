// MAC unit: multiply-accumulate  (acc <= acc + a*b)
// Signed 8-bit inputs, signed 20-bit accumulator.
module mac #(
    parameter IN_W  = 8,
    parameter ACC_W = 20
)(
    input  wire                     clk,
    input  wire                     rst,    // synchronous reset: acc = 0
    input  wire                     clear,  // start a new sum: acc = 0
    input  wire                     en,     // when 1: acc = acc + a*b
    input  wire signed [IN_W-1:0]   a,
    input  wire signed [IN_W-1:0]   b,
    output reg  signed [ACC_W-1:0]  acc
);
    wire signed [2*IN_W-1:0] product = a * b;   // 8x8 -> 16 bits

    always @(posedge clk) begin
        if (rst || clear)
            acc <= 0;
        else if (en)
            acc <= acc + product;               // product is sign-extended
    end
endmodule
