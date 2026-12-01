
module audio_input (
    input clk,
    input resetn,

    // Live audio capture control
    input start,

    // Input from audio_decimator
    input signed [15:0] audio_in,
    input sample_valid_in,

    // Output to FFT
    output reg signed [15:0] audio_sample,
    output wire sample_valid,
    input sample_ready,

    // Controller status
    output wire busy,
    output wire frame_ready,
    output wire done
);

    // FSM states
    localparam IDLE        = 3'd0;
    localparam CAPTURE     = 3'd1;
    localparam READ_SAMPLE = 3'd2;
    localparam SEND_SAMPLE = 3'd3;
    localparam DONE        = 3'd4;

    reg [2:0] state;

    // Audio frame memory
    reg signed [15:0] sample_buffer [0:1023];

    // Memory address counters
    reg [9:0] write_index;
    reg [9:0] read_index;


    // Controller status
    assign busy = (state != IDLE) &&
                  (state != DONE);

    assign frame_ready = (state == READ_SAMPLE) ||
                         (state == SEND_SAMPLE);

    assign sample_valid = resetn &&
                          (state == SEND_SAMPLE);

    assign done = (state == DONE);


    // Synchronous memory write
    always @(posedge clk) begin

        if (resetn &&
            (state == CAPTURE) &&
            sample_valid_in) begin

            sample_buffer[write_index] <= audio_in;

        end

    end


    // Synchronous memory read
    always @(posedge clk) begin

        if (state == READ_SAMPLE) begin

            audio_sample <= sample_buffer[read_index];

        end

    end


    // Main controller
    always @(posedge clk) begin

        if (!resetn) begin

            state <= IDLE;

            write_index <= 10'd0;
            read_index  <= 10'd0;

        end

        else begin

            case (state)

                // Wait for capture request
                IDLE, DONE: begin

                    if (start) begin

                        write_index <= 10'd0;
                        read_index  <= 10'd0;

                        state <= CAPTURE;

                    end

                end


                // Capture 1024 consecutive samples
                CAPTURE: begin

                    if (sample_valid_in) begin

                        if (write_index == 10'd1023) begin

                            read_index <= 10'd0;

                            state <= READ_SAMPLE;

                        end

                        else begin

                            write_index <=
                                write_index + 10'd1;

                        end

                    end

                end


                // Read one sample from the buffer
                READ_SAMPLE: begin

                    state <= SEND_SAMPLE;

                end


                // Transfer sample to FFT
                SEND_SAMPLE: begin

                    if (sample_valid && sample_ready) begin

                        if (read_index == 10'd1023) begin

                            state <= DONE;

                        end

                        else begin

                            read_index <=
                                read_index + 10'd1;

                            state <= READ_SAMPLE;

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
