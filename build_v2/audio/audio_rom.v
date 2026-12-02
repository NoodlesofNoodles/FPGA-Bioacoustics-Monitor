`default_nettype none
module audio_rom (
    input wire clk,
    input wire [1:0] bird_id,
    input wire [14:0] address,
    output reg [31:0] audio_data
);
    // Keep the original 15-bit external interface.
    // Each compact ROM has 4096 words (12-bit address).
    wire address_valid = (address < 15'd4096);
    wire [11:0] safe_addr = address_valid ? address[11:0] : 12'd0;
    wire [31:0] hawk_data, chickadee_data, cardinal_data, owl_data;

    audio_rom_ip  ROM0 (.address(safe_addr), .clock(clk), .q(hawk_data));
    audio_rom1_ip ROM1 (.address(safe_addr), .clock(clk), .q(chickadee_data));
    audio_rom2_ip ROM2 (.address(safe_addr), .clock(clk), .q(cardinal_data));
    audio_rom3_ip ROM3 (.address(safe_addr), .clock(clk), .q(owl_data));

    // Align bird selection and validity with synchronous ROM reads.
    reg [1:0] bird_id_d;
    reg valid_d;
    always @(posedge clk) begin
        bird_id_d <= bird_id;
        valid_d <= address_valid;
    end
    always @(*) begin
        audio_data = 32'd0;
        if (valid_d) begin
            case (bird_id_d)
                2'b00: audio_data = hawk_data;
                2'b01: audio_data = chickadee_data;
                2'b10: audio_data = cardinal_data;
                2'b11: audio_data = owl_data;
                default: audio_data = 32'd0;
            endcase
        end
    end
endmodule
`default_nettype wire
