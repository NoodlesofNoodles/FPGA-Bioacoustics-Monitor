
module fft_controller (
    input clk,
    input resetn,
    input start,

    // Audio sample input
    input signed [15:0] audio_sample,
    input sample_valid,
    output sample_ready,

    // FFT output read address
    input [9:0] result_addr,

    // FFT memory control
    output reg [9:0] addr_a,
    output reg [9:0] addr_b,

    output reg we_a,
    output reg we_b,

    // Data written into FFT memory
    output reg signed [26:0] wr_real_a,
    output reg signed [26:0] wr_imag_a,

    output reg signed [26:0] wr_real_b,
    output reg signed [26:0] wr_imag_b,

    // Twiddle ROM address
    output reg [8:0] twiddle_index,

    // Results from butterfly module
    input signed [26:0] y0r,
    input signed [26:0] y0i,
    input signed [26:0] y1r,
    input signed [26:0] y1i,

    output done
);

    // FSM states
    localparam IDLE    = 3'd0;
    localparam LOAD    = 3'd1;
    localparam READ    = 3'd2;
    localparam COMPUTE = 3'd3;
    localparam WRITE   = 3'd4;
    localparam DONE    = 3'd5;

    reg [2:0] state;

    // Counters
    reg [9:0] sample_index;
    reg [3:0] stage;
    reg [9:0] group_base;
    reg [9:0] j;

    // Address generation
    wire [10:0] half_size;
    wire [10:0] group_size;
    wire [10:0] next_group;

    assign half_size = 11'd1 << stage;
    assign group_size = half_size << 1;
    assign next_group = {1'b0, group_base} + group_size;

    // Bit reversal
    wire [9:0] reversed_addr;

    assign reversed_addr = {
        sample_index[0],
        sample_index[1],
        sample_index[2],
        sample_index[3],
        sample_index[4],
        sample_index[5],
        sample_index[6],
        sample_index[7],
        sample_index[8],
        sample_index[9]
    };

    // Registers for butterfly results
    reg signed [26:0] result_y0r;
    reg signed [26:0] result_y0i;
    reg signed [26:0] result_y1r;
    reg signed [26:0] result_y1i;

    assign done = (state == DONE);
    assign sample_ready = resetn && (state == LOAD);


    // =====================================
    // Sequential logic: FSM and counters
    // =====================================

    always @(posedge clk) begin

        if (!resetn) begin

            state <= IDLE;

            sample_index <= 0;
            stage <= 0;
            group_base <= 0;
            j <= 0;

            result_y0r <= 0;
            result_y0i <= 0;
            result_y1r <= 0;
            result_y1i <= 0;

        end

        else begin

            case (state)

                IDLE: begin

                    if (start) begin
                        sample_index <= 0;
                        stage <= 0;
                        group_base <= 0;
                        j <= 0;

                        state <= LOAD;
                    end

                end


                LOAD: begin

                    if (sample_valid) begin

                        if (sample_index == 10'd1023) begin

                            stage <= 0;
                            group_base <= 0;
                            j <= 0;

                            state <= READ;

                        end

                        else begin
                            sample_index <= sample_index + 1'b1;
                        end

                    end

                end


                READ: begin

                    state <= COMPUTE;

                end


                COMPUTE: begin

                    // Save butterfly outputs
                    result_y0r <= y0r;
                    result_y0i <= y0i;

                    result_y1r <= y1r;
                    result_y1i <= y1i;

                    state <= WRITE;

                end


                WRITE: begin

                    // Last butterfly in current group?
                    if (j == half_size - 1'b1) begin

                        j <= 0;

                        // Last group in current stage?
                        if (next_group == 11'd1024) begin

                            group_base <= 0;

                            // Last FFT stage?
                            if (stage == 4'd9) begin

                                state <= DONE;

                            end

                            else begin

                                stage <= stage + 1'b1;
                                state <= READ;

                            end

                        end

                        else begin

                            group_base <= next_group[9:0];
                            state <= READ;

                        end

                    end

                    else begin

                        j <= j + 1'b1;
                        state <= READ;

                    end

                end


                DONE: begin

                    // Start a new FFT frame
                    if (start) begin

                        sample_index <= 0;
                        stage <= 0;
                        group_base <= 0;
                        j <= 0;

                        state <= LOAD;

                    end

                end


                default: begin
                    state <= IDLE;
                end

            endcase

        end

    end


    // =====================================
    // Combinational logic: control signals
    // =====================================

    always @(*) begin

        // Default values
        addr_a = 0;
        addr_b = 0;

        we_a = 0;
        we_b = 0;

        wr_real_a = 0;
        wr_imag_a = 0;

        wr_real_b = 0;
        wr_imag_b = 0;

        twiddle_index = 0;

        if (resetn) begin

            case (state)

                LOAD: begin

                    addr_a = reversed_addr;

                    wr_real_a = audio_sample;
                    wr_imag_a = 0;

                    we_a = sample_valid;

                end


                READ, COMPUTE: begin

                    addr_a = group_base + j;

                    addr_b = group_base + j
                             + half_size;

                    twiddle_index = j << (9 - stage);

                end


                WRITE: begin

                    addr_a = group_base + j;

                    addr_b = group_base + j
                             + half_size;

                    wr_real_a = result_y0r;
                    wr_imag_a = result_y0i;

                    wr_real_b = result_y1r;
                    wr_imag_b = result_y1i;

                    we_a = 1'b1;
                    we_b = 1'b1;

                end


                DONE: begin

                    addr_a = result_addr;

                end

            endcase

        end

    end

endmodule
