
module audio_rom_controller (
    input clk,
    input resetn,

    // Reference initialization controller
    input start,
    input [1:0] bird_id,

    // Audio ROM interface
    output reg [14:0] rom_address,
    output reg [1:0] rom_bird_id,
    input [31:0] rom_data,

    // FFT sample interface
    output reg signed [15:0] audio_sample,
    output reg sample_valid,
    input sample_ready,

    // Controller status
    output wire busy,
    output wire done
);

    // Configurable reference frame addresses
    parameter HAWK_START      = 15'd0;
    parameter CHICKADEE_START = 15'd1024;
    parameter CARDINAL_START  = 15'd8192;
    parameter OWL_START       = 15'd9728;

    // FSM states
    localparam IDLE        = 3'd0;
    localparam READ_WORD   = 3'd1;
    localparam BUFFER_WORD = 3'd2;
    localparam SEND_HIGH   = 3'd3;
    localparam SEND_LOW    = 3'd4;
    localparam DONE        = 3'd5;

    reg [2:0] state;

    // Counts accepted audio samples
    reg [9:0] sample_count;

    // Stores two consecutive audio samples
    reg [31:0] word_buffer;

    // Controller status signals
    assign busy = (state != IDLE) &&
                  (state != DONE);

    assign done = (state == DONE);


    // Combinational FFT output logic
    always @(*) begin

        audio_sample = 16'sd0;
        sample_valid = 1'b0;

        case (state)

            SEND_HIGH: begin

                audio_sample =
                    $signed(word_buffer[31:16]);

                sample_valid = resetn;

            end

            SEND_LOW: begin

                audio_sample =
                    $signed(word_buffer[15:0]);

                sample_valid = resetn;

            end

            default: begin

                audio_sample = 16'sd0;
                sample_valid = 1'b0;

            end

        endcase

    end


    // Sequential controller logic
    always @(posedge clk) begin

        if (!resetn) begin

            state <= IDLE;

            rom_address <= 15'd0;
            rom_bird_id <= 2'b00;

            sample_count <= 10'd0;
            word_buffer <= 32'd0;

        end

        else begin

            case (state)

                // Wait for initialization request
                IDLE, DONE: begin

                    if (start) begin

                        rom_bird_id <= bird_id;

                        sample_count <= 10'd0;
                        word_buffer <= 32'd0;

                        // Select reference frame
                        case (bird_id)

                            2'b00:
                                rom_address <= HAWK_START;

                            2'b01:
                                rom_address <= CHICKADEE_START;

                            2'b10:
                                rom_address <= CARDINAL_START;

                            2'b11:
                                rom_address <= OWL_START;

                            default:
                                rom_address <= 15'd0;

                        endcase

                        state <= READ_WORD;

                    end

                end


                // Allow synchronous ROM to read
                READ_WORD: begin

                    state <= BUFFER_WORD;

                end


                // Store the ROM output
                BUFFER_WORD: begin

                    word_buffer <= rom_data;

                    state <= SEND_HIGH;

                end


                // Send first 16-bit sample
                SEND_HIGH: begin

                    if (sample_valid && sample_ready) begin

                        sample_count <= sample_count + 10'd1;

                        state <= SEND_LOW;

                    end

                end


                // Send second 16-bit sample
                SEND_LOW: begin

                    if (sample_valid && sample_ready) begin

                        // Final sample accepted by FFT
                        if (sample_count == 10'd1023) begin

                            state <= DONE;

                        end

                        else begin

                            sample_count <= sample_count + 10'd1;

                            rom_address <= rom_address + 15'd1;

                            state <= READ_WORD;

                        end

                    end

                end


                // Safety fallback
                default: begin

                    state <= IDLE;

                end

            endcase

        end

    end

endmodule
