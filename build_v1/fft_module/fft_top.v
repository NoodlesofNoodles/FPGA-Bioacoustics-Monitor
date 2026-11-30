
module fft_top (
    input clk,
    input resetn,
    input start,

    // Audio input
    input signed [15:0] audio_sample,
    input sample_valid,
    output sample_ready,

    // Frequency-domain output
    input [9:0] result_addr,

    output signed [26:0] result_real,
    output signed [26:0] result_imag,

    output done
);

    // =====================================
    // Memory control signals
    // =====================================

    wire [9:0] addr_a;
    wire [9:0] addr_b;

    wire we_a;
    wire we_b;

    // Memory write data
    wire signed [26:0] wr_real_a;
    wire signed [26:0] wr_imag_a;

    wire signed [26:0] wr_real_b;
    wire signed [26:0] wr_imag_b;

    // Memory read data
    wire signed [26:0] rd_real_a;
    wire signed [26:0] rd_imag_a;

    wire signed [26:0] rd_real_b;
    wire signed [26:0] rd_imag_b;


    // =====================================
    // Twiddle ROM signals
    // =====================================

    wire [8:0] twiddle_index;

    wire signed [15:0] wr;
    wire signed [15:0] wi;


    // =====================================
    // Butterfly output signals
    // =====================================

    wire signed [26:0] y0r;
    wire signed [26:0] y0i;

    wire signed [26:0] y1r;
    wire signed [26:0] y1i;


    // =====================================
    // FFT Controller
    // =====================================

    fft_controller CONTROLLER (
        .clk(clk),
        .resetn(resetn),
        .start(start),

        .audio_sample(audio_sample),
        .sample_valid(sample_valid),
        .sample_ready(sample_ready),

        .result_addr(result_addr),

        .addr_a(addr_a),
        .addr_b(addr_b),

        .we_a(we_a),
        .we_b(we_b),

        .wr_real_a(wr_real_a),
        .wr_imag_a(wr_imag_a),

        .wr_real_b(wr_real_b),
        .wr_imag_b(wr_imag_b),

        .twiddle_index(twiddle_index),

        .y0r(y0r),
        .y0i(y0i),

        .y1r(y1r),
        .y1i(y1i),

        .done(done)
    );


    // =====================================
    // FFT Working Memory
    // =====================================

    fft_memory #(
        .DATA_WIDTH(27),
        .ADDR_WIDTH(10),
        .N(1024)
    ) MEMORY (
        .clk(clk),

        // Port A
        .addr_a(addr_a),
        .we_a(we_a),

        .wr_real_a(wr_real_a),
        .wr_imag_a(wr_imag_a),

        .rd_real_a(rd_real_a),
        .rd_imag_a(rd_imag_a),

        // Port B
        .addr_b(addr_b),
        .we_b(we_b),

        .wr_real_b(wr_real_b),
        .wr_imag_b(wr_imag_b),

        .rd_real_b(rd_real_b),
        .rd_imag_b(rd_imag_b)
    );


    // =====================================
    // Twiddle Factor ROM
    // =====================================

    twiddle_rom ROM (
        .clk(clk),
        .k(twiddle_index),

        .wr(wr),
        .wi(wi)
    );


    // =====================================
    // FFT Butterfly
    // =====================================

    fft_butterfly #(
        .DATA_WIDTH(27),
        .TW_WIDTH(16),
        .FRAC_BITS(15)
    ) BUTTERFLY (

        // Complex input A
        .ar(rd_real_a),
        .ai(rd_imag_a),

        // Complex input B
        .br(rd_real_b),
        .bi(rd_imag_b),

        // Twiddle factor
        .wr(wr),
        .wi(wi),

        // Complex output Y0
        .y0r(y0r),
        .y0i(y0i),

        // Complex output Y1
        .y1r(y1r),
        .y1i(y1i)
    );


    // =====================================
    // Final FFT output
    // =====================================

    assign result_real = rd_real_a;
    assign result_imag = rd_imag_a;

endmodule
