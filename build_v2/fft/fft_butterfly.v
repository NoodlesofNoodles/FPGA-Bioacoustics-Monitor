module fft_butterfly #(
    parameter DATA_WIDTH = 27,
    parameter TW_WIDTH = 16,
    parameter FRAC_BITS = 15
)(
    input signed [DATA_WIDTH-1:0] ar,
    input signed [DATA_WIDTH-1:0] ai,

    input signed [DATA_WIDTH-1:0] br,
    input signed [DATA_WIDTH-1:0] bi,

    input signed [TW_WIDTH-1:0] wr,
    input signed [TW_WIDTH-1:0] wi,

    output signed [DATA_WIDTH-1:0] y0r,
    output signed [DATA_WIDTH-1:0] y0i,

    output signed [DATA_WIDTH-1:0] y1r,
    output signed [DATA_WIDTH-1:0] y1i
);

    localparam PROD_WIDTH = DATA_WIDTH + TW_WIDTH;
    localparam WB_WIDTH = PROD_WIDTH + 1 - FRAC_BITS;

    // Four real multiplications
    wire signed [PROD_WIDTH-1:0] p1, p2, p3, p4;

    assign p1 = br * wr;
    assign p2 = bi * wi;
    assign p3 = br * wi;
    assign p4 = bi * wr;

    // Complex multiplication
    wire signed [PROD_WIDTH:0] mult_r, mult_i;

    assign mult_r = p1 - p2;
    assign mult_i = p3 + p4;

    // Restore fixed-point scaling
    wire signed [WB_WIDTH-1:0] wb_r, wb_i;

    assign wb_r = mult_r >>> FRAC_BITS;
    assign wb_i = mult_i >>> FRAC_BITS;

    // Butterfly outputs
    assign y0r = ar + wb_r;
    assign y0i = ai + wb_i;

    assign y1r = ar - wb_r;
    assign y1i = ai - wb_i;

endmodule
