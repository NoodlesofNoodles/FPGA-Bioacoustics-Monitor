`default_nettype none
module audio_rom_controller (
    input wire clk, resetn, start,
    input wire [1:0] bird_id,
    input wire [2:0] frame_id,
    output reg [14:0] rom_address,
    output reg [1:0] rom_bird_id,
    input wire [31:0] rom_data,
    output wire signed [15:0] audio_sample,
    output wire sample_valid,
    input wire sample_ready,
    output wire busy, done
);
    // Eight compact frames, 512 packed words each.
    localparam IDLE=3'd0, READ_WORD=3'd1, BUFFER_WORD=3'd2,
               SEND_HIGH=3'd3, SEND_LOW=3'd4, DONE=3'd5;
    reg [2:0] state;
    reg [31:0] word_buffer;
    reg [8:0] word_count;
    assign sample_valid = resetn && ((state==SEND_HIGH)||(state==SEND_LOW));
    assign audio_sample = (state==SEND_HIGH) ? word_buffer[31:16] : word_buffer[15:0];
    assign busy = resetn && (state!=IDLE) && (state!=DONE);
    assign done = (state==DONE);
    always @(posedge clk) begin
        if (!resetn) begin
            state <= IDLE;
            rom_address <= 0;
            rom_bird_id <= 0;
            word_buffer <= 0;
            word_count <= 0;
        end else begin
            case (state)
                IDLE, DONE: if (start) begin
                    rom_address <= {3'b000, frame_id, 9'b000000000};
                    rom_bird_id <= bird_id;
                    word_count <= 0;
                    state <= READ_WORD;
                end
                READ_WORD: state <= BUFFER_WORD;
                BUFFER_WORD: begin
                    word_buffer <= rom_data;
                    state <= SEND_HIGH;
                end
                SEND_HIGH: if (sample_ready) state <= SEND_LOW;
                SEND_LOW: if (sample_ready) begin
                    if (word_count==9'd511) state <= DONE;
                    else begin
                        word_count <= word_count + 1'b1;
                        rom_address <= rom_address + 1'b1;
                        state <= READ_WORD;
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
`default_nettype wire
