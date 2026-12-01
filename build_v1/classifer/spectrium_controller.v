
module spectrum_controller (
    input clk,
    input resetn,
    input start,

    // FFT interface
    input fft_done,

    output [9:0] fft_result_addr,

    input signed [26:0] fft_real,
    input signed [26:0] fft_imag,

    // Spectrum memory read interface
    input [9:0] spectrum_addr,
    output wire [54:0] spectrum_data,

    // Maximum power of current spectrum
    output reg [54:0] max_power,

    output done
);

    // FSM states
    localparam IDLE     = 3'd0;
    localparam READ_BIN = 3'd1;
    localparam SEND_MAG = 3'd2;
    localparam WAIT_MAG = 3'd3;
    localparam STORE    = 3'd4;
    localparam DONE     = 3'd5;

    reg [2:0] state;

    // Current frequency bin
    reg [9:0] bin_index;

    // Power spectrum memory signals
    wire [54:0] power_q;
    wire power_wren;
    reg spectrum_addr_valid;

    // Magnitude module signals
    wire mag_valid_in;
    wire mag_valid_out;
    wire [54:0] mag_power;

    // Temporary power register
    reg [54:0] power_buffer;


    // =====================================
    // Control signals
    // =====================================

    assign fft_result_addr = bin_index;

    assign mag_valid_in = (state == SEND_MAG);

    assign done = (state == DONE);

    assign power_wren = resetn && (state == STORE);


    // =====================================
    // Quartus-generated power RAM
    // =====================================

    power_ram_ip POWER_RAM (
        .clock(clk),

        // Write port
        .wraddress(bin_index),
        .data(power_buffer),
        .wren(power_wren),

        // Read port
        .rdaddress(spectrum_addr),
        .q(power_q)
    );


    // =====================================
    // Synchronize read validity
    // =====================================

    always @(posedge clk) begin

        if (!resetn)
            spectrum_addr_valid <= 1'b0;

        else
            spectrum_addr_valid <=
                (spectrum_addr <= 10'd512);

    end

    assign spectrum_data = spectrum_addr_valid
                           ? power_q
                           : 55'd0;


    // =====================================
    // Magnitude module
    // =====================================

    magnitude #(
        .DATA_WIDTH(27)
    ) MAG (
        .clk(clk),
        .resetn(resetn),

        .valid_in(mag_valid_in),

        .real_in(fft_real),
        .imag_in(fft_imag),

        .power(mag_power),
        .valid_out(mag_valid_out)
    );


    // =====================================
    // Finite state machine
    // =====================================

    always @(posedge clk) begin

        if (!resetn) begin

            state <= IDLE;
            bin_index <= 0;
            max_power <= 0;
            power_buffer <= 0;

        end

        else begin

            case (state)

                IDLE: begin

                    if (start && fft_done) begin

                        bin_index <= 0;
                        max_power <= 0;

                        state <= READ_BIN;

                    end

                end


                READ_BIN: begin

                    // Wait for synchronous FFT RAM
                    state <= SEND_MAG;

                end


                SEND_MAG: begin

                    // Magnitude receives FFT data
                    state <= WAIT_MAG;

                end


                WAIT_MAG: begin

                    if (mag_valid_out) begin

                        power_buffer <= mag_power;

                        state <= STORE;

                    end

                end


                STORE: begin

                    // Update maximum power
                    if (power_buffer > max_power)
                        max_power <= power_buffer;

                    // Check last frequency bin
                    if (bin_index == 10'd512) begin

                        state <= DONE;

                    end

                    else begin

                        bin_index <= bin_index + 1'b1;

                        state <= READ_BIN;

                    end

                end


                DONE: begin

                    // Start extracting a new spectrum
                    if (start && fft_done) begin

                        bin_index <= 0;
                        max_power <= 0;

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
