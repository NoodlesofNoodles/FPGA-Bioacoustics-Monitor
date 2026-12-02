
module classifier (
    input clk,
    input resetn,
    input start,

    // Reference initialization status
    input init_done,

    // Normalization status
    input normalization_done,
    input normalization_silence,

    // Current feature RAM read interface
    output [9:0] feature_addr,
    input [15:0] feature_data,

    // Reference feature RAM read interface
    output [1:0] ref_read_bird_id,
    output [2:0] ref_read_frame_id,
    output [9:0] ref_read_bin_index,
    input [15:0] ref_read_data,

    // Classification results
    output reg [1:0] bird_id,
    output reg [25:0] best_distance,

    // Status signals
    output done,
    output reg result_valid
);

    // =====================================
    // FSM states
    // =====================================

    localparam IDLE       = 3'd0;
    localparam READ_BIN   = 3'd1;
    localparam ACCUMULATE = 3'd2;
    localparam COMPARE    = 3'd3;
    localparam NEXT_BIRD  = 3'd4;
    localparam DONE       = 3'd5;

    reg [2:0] state;


    // =====================================
    // Internal registers
    // =====================================

    // Reference bird being compared
    reg [1:0] current_bird;
    reg [2:0] current_frame;

    // Current frequency bin
    reg [9:0] bin_index;

    // Accumulated spectral distance
    reg [25:0] distance;


    // =====================================
    // Arithmetic signals
    // =====================================

    wire [15:0] abs_difference;

    wire [25:0] next_distance;


    // =====================================
    // Memory read addresses
    // =====================================

    assign feature_addr = bin_index;

    assign ref_read_bin_index = bin_index;

    assign ref_read_bird_id = current_bird;
    assign ref_read_frame_id = current_frame;


    // =====================================
    // Absolute difference calculation
    // =====================================

    assign abs_difference =
        (feature_data >= ref_read_data)
        ? (feature_data - ref_read_data)
        : (ref_read_data - feature_data);


    // =====================================
    // Distance accumulation
    // =====================================

    assign next_distance =
        distance + {10'd0, abs_difference};


    // =====================================
    // Completion signal
    // =====================================

    assign done = (state == DONE);


    // =====================================
    // Finite state machine
    // =====================================

    always @(posedge clk) begin

        if (!resetn) begin

            state <= IDLE;

            current_bird <= 2'b00;
                        current_frame <= 3'd0;

            bin_index <= 10'd0;

            distance <= 26'd0;

            best_distance <= 26'h3FFFFFF;

            bird_id <= 2'b00;

            result_valid <= 1'b0;

        end

        else begin

            case (state)

                // =========================
                // Wait for normalized input
                // =========================

                IDLE: begin

                    if (start &&
                        init_done &&
                        normalization_done) begin

                        current_bird <= 2'b00;
                        current_frame <= 3'd0;

                        bin_index <= 10'd0;

                        distance <= 26'd0;

                        best_distance <=
                            26'h3FFFFFF;

                        result_valid <= 1'b0;

                        if (normalization_silence)
                            state <= DONE;

                        else
                            state <= READ_BIN;

                    end

                end


                // =========================
                // Read both feature memories
                // =========================

                READ_BIN: begin

                    // Wait for synchronous
                    // RAM read operations

                    state <= ACCUMULATE;

                end


                // =========================
                // Accumulate absolute error
                // =========================

                ACCUMULATE: begin

                    distance <= next_distance;

                    if (bin_index == 10'd512) begin

                        state <= COMPARE;

                    end

                    else begin

                        bin_index <=
                            bin_index + 1'b1;

                        state <= READ_BIN;

                    end

                end


                // =========================
                // Compare total distance
                // =========================

                COMPARE: begin

                    if (distance < best_distance) begin

                        best_distance <= distance;

                        bird_id <= current_bird;

                    end

                    state <= NEXT_BIRD;

                end


                // =========================
                // Select next reference bird
                // =========================

                NEXT_BIRD: begin

                    if (current_frame != 3'd7) begin
                        current_frame <= current_frame + 1'b1;
                        bin_index <= 10'd0;
                        distance <= 26'd0;
                        state <= READ_BIN;
                    end
                    else if (current_bird == 2'b11) begin

                        result_valid <= 1'b1;

                        state <= DONE;

                    end

                    else begin

                        current_bird <=
                            current_bird + 1'b1;
                        current_frame <= 3'd0;

                        bin_index <= 10'd0;

                        distance <= 26'd0;

                        state <= READ_BIN;

                    end

                end


                // =========================
                // Classification completed
                // =========================

                DONE: begin

                    // Accept next classification
                    if (start &&
                        init_done &&
                        normalization_done) begin

                        current_bird <= 2'b00;
                        current_frame <= 3'd0;

                        bin_index <= 10'd0;

                        distance <= 26'd0;

                        best_distance <=
                            26'h3FFFFFF;

                        result_valid <= 1'b0;

                        if (normalization_silence)
                            state <= DONE;

                        else
                            state <= READ_BIN;

                    end

                end


                default: begin

                    state <= IDLE;

                    result_valid <= 1'b0;

                end

            endcase

        end

    end

endmodule
