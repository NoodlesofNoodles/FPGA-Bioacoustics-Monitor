module twiddle_rom (clk, k, wr, wi);

    input wire clk;
    input wire [8:0] k;

    output wire signed [15:0] wr;
    output wire signed [15:0] wi;

    wire [31:0] q;

    twiddle_rom_ip ROM (
        .address(k),
        .clock(clk),
        .q(q)
    );

    assign wr = q[31:16];
    assign wi = q[15:0];

endmodule

