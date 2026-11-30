
module normalization (
    input clk,
    input resetn,
    input start,

    // Spectrum controller interface
    input spectrum_done,
    input [54:0] spectrum_data,
    input [54:0] max_power,

    output [9:0] spectrum_addr,

    // Normalized memory read interface
    input [9:0] feature_addr,
    output reg [15:0] feature_data,

    output done,
    output reg silence
);

    // FSM states
    localparam IDLE     = 3'd0;
    localparam READ_BIN = 3'd1;
    localparam PREPARE  = 3'd2;
    localparam DIVIDE   = 3'd3;
    localparam STORE    = 3'd4;
    localparam DONE     = 3'd5;

    reg [2:0] state;

    // Frequency bin counter
    reg [9:0] bin_index;

    // Normalized feature memory
    reg [15:0] feature_mem [0:512];

    // Save maximum power for current frame
    reg [54:0] max_power_reg;

    // Division registers
    reg [70:0] dividend;
    reg [70:0] quotient;
    reg [55:0] remainder;

    reg [6:0] div_count;

    // Temporary normalized result
    reg [15:0] normalized_value;

    // Calculate power * 65535
    wire [70:0] extended_power;
    wire [70:0] numerator;

    assign extended_power = {16'b0, spectrum_data};

    assign numerator =
        (extended_power << 16) - extended_power;

    // Restoring division signals
    wire [55:0] shifted_remainder;
    wire [55:0] divisor_extended;

    assign shifted_remainder =
        {remainder[54:0], dividend[70]};

    assign divisor_extended =
        {1'b0, max_power_reg};

    wire quotient_bit;

    assign quotient_bit =
        (shifted_remainder >= divisor_extended);

    wire [70:0] next_quotient;

    assign next_quotient =
        {quotient[69:0], quotient_bit};

    // Output control signals
    assign spectrum_addr = bin_index;
    assign done = (state == DONE);


    // =====================================
    // Normalized feature memory
    // =====================================

    always @(posedge clk) begin

        if (resetn && state == STORE)
            feature_mem[bin_index] <= normalized_value;

        if (feature_addr <= 10'd512)
            feature_data <= feature_mem[feature_addr];
        else
            feature_data <= 16'd0;

    end


    // =====================================
    // Normalization FSM
    // =====================================

    always @(posedge clk) begin

        if (!resetn) begin

            state <= IDLE;

            bin_index <= 0;

            max_power_reg <= 0;

            dividend <= 0;
            quotient <= 0;
            remainder <= 0;

            div_count <= 0;

            normalized_value <= 0;

            silence <= 0;

        end

        else begin

            case (state)

                IDLE, DONE: begin

                    if (start && spectrum_done) begin

                        bin_index <= 0;

                        max_power_reg <= max_power;

                        silence <= (max_power == 0);

                        state <= READ_BIN;

                    end

                end


                READ_BIN: begin

                    // Wait for synchronous RAM read

                    state <= PREPARE;

                end


                PREPARE: begin

                    // Avoid division by zero
                    if (max_power_reg == 0) begin

                        normalized_value <= 0;

                        state <= STORE;

                    end

                    // Maximum power becomes 65535
                    else if (spectrum_data >=
                             max_power_reg) begin

                        normalized_value <= 16'hFFFF;

                        state <= STORE;

                    end

                    // Zero power becomes zero
                    else if (spectrum_data == 0) begin

                        normalized_value <= 0;

                        state <= STORE;

                    end

                    else begin

                        dividend <= numerator;

                        quotient <= 0;
                        remainder <= 0;

                        div_count <= 0;

                        state <= DIVIDE;

                    end

                end


                DIVIDE: begin

                    dividend <= dividend << 1;

                    quotient <= next_quotient;

                    if (quotient_bit) begin

                        remainder <= shifted_remainder
                                   - divisor_extended;

                    end

                    else begin

                        remainder <= shifted_remainder;

                    end

                    // Last bit of the division
                    if (div_count == 7'd70) begin

                        normalized_value <=
                            next_quotient[15:0];

                        state <= STORE;

                    end

                    else begin

                        div_count <= div_count + 1'b1;

                    end

                end


                STORE: begin

                    if (bin_index == 10'd512) begin

                        state <= DONE;

                    end

                    else begin

                        bin_index <= bin_index + 1'b1;

                        state <= READ_BIN;

                    end

                end


                default: begin

                    state <= IDLE;

                end

            endcase

        end

    end

endmodule
