
module normalization (
    input clk,
    input resetn,
    input start,

    // Spectrum controller interface
    input spectrum_done,

    input [54:0] spectrum_data,
    input [54:0] max_power,

    output [9:0] spectrum_addr,

    // Normalized feature memory interface
    input [9:0] feature_addr,
    output wire [15:0] feature_data,

    // Status signals
    output done,
    output reg silence
);

    // =====================================
    // FSM states
    // =====================================

    localparam IDLE     = 3'd0;
    localparam READ_BIN = 3'd1;
    localparam PREPARE  = 3'd2;
    localparam DIVIDE   = 3'd3;
    localparam STORE    = 3'd4;
    localparam DONE     = 3'd5;

    reg [2:0] state;


    // =====================================
    // Internal registers
    // =====================================

    // Current frequency bin
    reg [9:0] bin_index;

    // Maximum power of current spectrum
    reg [54:0] max_power_reg;

    // Normalized feature
    reg [15:0] normalized_value;


    // =====================================
    // Sequential divider registers
    // =====================================

    reg [70:0] dividend;
    reg [70:0] quotient;
    reg [55:0] remainder;
    reg [6:0] div_count;

    wire [55:0] shifted_remainder;
    wire [55:0] divisor_ext;

    wire quotient_bit;

    wire [55:0] next_remainder;
    wire [70:0] next_quotient;

    wire [70:0] extended_power;
    wire [70:0] numerator;


    // =====================================
    // Feature RAM signals
    // =====================================

    wire [15:0] feature_q;
    wire feature_wren;

    reg feature_addr_valid;


    // =====================================
    // Control signals
    // =====================================

    assign spectrum_addr = bin_index;

    assign done = (state == DONE);

    assign feature_wren =
        resetn && (state == STORE);


    // =====================================
    // Numerator calculation
    //
    // P[k] * 65535
    // = (P[k] << 16) - P[k]
    // =====================================

    assign extended_power =
        {16'd0, spectrum_data};

    assign numerator =
        (extended_power << 16)
        - extended_power;


    // =====================================
    // Restoring binary division
    // =====================================

    assign divisor_ext =
        {1'b0, max_power_reg};

    assign shifted_remainder =
        {remainder[54:0], dividend[70]};

    assign quotient_bit =
        (shifted_remainder >= divisor_ext);

    assign next_remainder =
        quotient_bit
        ? shifted_remainder - divisor_ext
        : shifted_remainder;

    assign next_quotient =
        {quotient[69:0], quotient_bit};


    // =====================================
    // Quartus-generated feature RAM
    // =====================================

    feature_ram_ip FEATURE_RAM (
        .clock(clk),

        // Write port
        .wraddress(bin_index),
        .data(normalized_value),
        .wren(feature_wren),

        // Read port
        .rdaddress(feature_addr),
        .q(feature_q)
    );


    // =====================================
    // Synchronize memory read validity
    // =====================================

    always @(posedge clk) begin

        if (!resetn)

            feature_addr_valid <= 1'b0;

        else

            feature_addr_valid <=
                (feature_addr <= 10'd512);

    end


    // Output normalized feature
    assign feature_data =
        feature_addr_valid
        ? feature_q
        : 16'd0;


    // =====================================
    // Finite state machine
    // =====================================

    always @(posedge clk) begin

        if (!resetn) begin

            state <= IDLE;

            bin_index <= 0;

            max_power_reg <= 0;

            normalized_value <= 0;

            dividend <= 0;
            quotient <= 0;
            remainder <= 0;
            div_count <= 0;

            silence <= 1'b0;

        end

        else begin

            case (state)

                // =========================
                // Wait for completed spectrum
                // =========================

                IDLE: begin

                    if (start && spectrum_done) begin

                        bin_index <= 0;

                        max_power_reg <= max_power;

                        silence <=
                            (max_power == 55'd0);

                        state <= READ_BIN;

                    end

                end


                // =========================
                // Wait for spectrum RAM
                // =========================

                READ_BIN: begin

                    state <= PREPARE;

                end


                // =========================
                // Prepare normalization
                // =========================

                PREPARE: begin

                    // Silence or zero-power bin
                    if ((max_power_reg == 55'd0)
                        || (spectrum_data == 55'd0)) begin

                        normalized_value <= 16'd0;

                        state <= STORE;

                    end

                    // Maximum-power bin
                    else if (spectrum_data >=
                             max_power_reg) begin

                        normalized_value <= 16'hFFFF;

                        state <= STORE;

                    end

                    // Prepare sequential division
                    else begin

                        dividend <= numerator;

                        quotient <= 0;

                        remainder <= 0;

                        div_count <= 7'd71;

                        state <= DIVIDE;

                    end

                end


                // =========================
                // Perform binary division
                // =========================

                DIVIDE: begin

                    dividend <=
                        {dividend[69:0], 1'b0};

                    remainder <= next_remainder;

                    quotient <= next_quotient;

                    div_count <= div_count - 1'b1;


                    // Last division iteration
                    if (div_count == 7'd1) begin

                        normalized_value <=
                            next_quotient[15:0];

                        state <= STORE;

                    end

                end


                // =========================
                // Store normalized feature
                // =========================

                STORE: begin

                    // RAM writes automatically
                    // because feature_wren = 1

                    if (bin_index == 10'd512) begin

                        state <= DONE;

                    end

                    else begin

                        bin_index <= bin_index + 1'b1;

                        state <= READ_BIN;

                    end

                end


                // =========================
                // Normalization completed
                // =========================

                DONE: begin

                    if (start && spectrum_done) begin

                        bin_index <= 0;

                        max_power_reg <= max_power;

                        silence <=
                            (max_power == 55'd0);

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
