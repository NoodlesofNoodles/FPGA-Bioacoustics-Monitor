
module fft_memory #(
    parameter DATA_WIDTH = 27,
    parameter ADDR_WIDTH = 10,
    parameter N = 1024
)(
    input clk,

    // Port A
    input [ADDR_WIDTH-1:0] addr_a,
    input we_a,

    input signed [DATA_WIDTH-1:0] wr_real_a,
    input signed [DATA_WIDTH-1:0] wr_imag_a,

    output reg signed [DATA_WIDTH-1:0] rd_real_a,
    output reg signed [DATA_WIDTH-1:0] rd_imag_a,

    // Port B
    input [ADDR_WIDTH-1:0] addr_b,
    input we_b,

    input signed [DATA_WIDTH-1:0] wr_real_b,
    input signed [DATA_WIDTH-1:0] wr_imag_b,

    output reg signed [DATA_WIDTH-1:0] rd_real_b,
    output reg signed [DATA_WIDTH-1:0] rd_imag_b
);

    // Working memory
    reg signed [DATA_WIDTH-1:0] real_mem [0:N-1];
    reg signed [DATA_WIDTH-1:0] imag_mem [0:N-1];

    // Port A
    always @(posedge clk) begin

        if (we_a) begin
            real_mem[addr_a] <= wr_real_a;
            imag_mem[addr_a] <= wr_imag_a;
        end

        rd_real_a <= real_mem[addr_a];
        rd_imag_a <= imag_mem[addr_a];

    end

    // Port B
    always @(posedge clk) begin

        if (we_b) begin
            real_mem[addr_b] <= wr_real_b;
            imag_mem[addr_b] <= wr_imag_b;
        end

        rd_real_b <= real_mem[addr_b];
        rd_imag_b <= imag_mem[addr_b];

    end

endmodule
