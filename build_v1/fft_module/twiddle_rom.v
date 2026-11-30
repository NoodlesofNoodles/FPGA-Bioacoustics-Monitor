module twiddle_rom (
    input clk,
    input [8:0] k,

    output signed [15:0] wr,
    output signed [15:0] wi
);

    reg [31:0] rom [0:511];
    reg [31:0] data;

    initial begin
        $readmemh("twiddle_rom.hex", rom);
    end

    always @(posedge clk) begin
        data <= rom[k];
    end

    assign wr = data[31:16];
    assign wi = data[15:0];

endmodule
