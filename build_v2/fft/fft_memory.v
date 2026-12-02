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

    output wire signed [DATA_WIDTH-1:0] rd_real_a,
    output wire signed [DATA_WIDTH-1:0] rd_imag_a,

    // Port B
    input [ADDR_WIDTH-1:0] addr_b,
    input we_b,

    input signed [DATA_WIDTH-1:0] wr_real_b,
    input signed [DATA_WIDTH-1:0] wr_imag_b,

    output wire signed [DATA_WIDTH-1:0] rd_real_b,
    output wire signed [DATA_WIDTH-1:0] rd_imag_b
);

    // Combined real and imaginary data
    wire [2*DATA_WIDTH-1:0] q_a;
    wire [2*DATA_WIDTH-1:0] q_b;


    // Quartus-generated true dual-port RAM
    fft_ram_ip RAM (
        .clock(clk),

        // Port A
        .address_a(addr_a),
        .data_a({wr_real_a, wr_imag_a}),
        .wren_a(we_a),
        .q_a(q_a),

        // Port B
        .address_b(addr_b),
        .data_b({wr_real_b, wr_imag_b}),
        .wren_b(we_b),
        .q_b(q_b)
    );


    // Separate real and imaginary components
    assign {rd_real_a, rd_imag_a} = q_a;
    assign {rd_real_b, rd_imag_b} = q_b;

endmodule