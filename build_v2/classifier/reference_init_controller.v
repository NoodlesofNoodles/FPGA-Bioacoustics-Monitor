
module reference_init_controller (
    input clk,
    input resetn,

    // Reference audio ROM interface
    output reg [1:0] audio_bird_id,
    output reg [2:0] audio_frame_id,
    output audio_start,

    // FFT interface
    output fft_start,
    input fft_done,

    // Spectrum controller interface
    output spectrum_start,
    input spectrum_done,

    // Normalization interface
    output normalization_start,
    input normalization_done,
    input normalization_silence,

    // Normalized feature RAM interface
    output [9:0] feature_addr,
    input [15:0] feature_data,

    // Reference feature RAM write interface
    output ref_write_enable,
    output [1:0] ref_write_bird_id,
    output [2:0] ref_write_frame_id,
    output [9:0] ref_write_bin_index,
    output [15:0] ref_write_data,

    // Initialization status
    output init_busy,
    output init_done,
    output init_error
);

    // =====================================
    // FSM states
    // =====================================

    localparam IDLE           = 4'd0;
    localparam START_FFT      = 4'd1;
    localparam START_AUDIO    = 4'd2;
    localparam WAIT_FFT       = 4'd3;

    localparam START_SPECTRUM = 4'd4;
    localparam WAIT_SPECTRUM  = 4'd5;

    localparam START_NORM     = 4'd6;
    localparam WAIT_NORM      = 4'd7;

    localparam READ_FEATURE   = 4'd8;
    localparam WRITE_FEATURE  = 4'd9;

    localparam NEXT_BIRD      = 4'd10;
    localparam DONE           = 4'd11;
    localparam ERROR          = 4'd12;

    reg [3:0] state;


    // =====================================
    // Internal registers
    // =====================================

    reg [9:0] bin_index;


    // =====================================
    // Control signals
    // =====================================

    assign fft_start =
        resetn && (state == START_FFT);

    assign audio_start =
        resetn && (state == START_AUDIO);

    assign spectrum_start =
        resetn && (state == START_SPECTRUM);

    assign normalization_start =
        resetn && (state == START_NORM);


    // =====================================
    // Feature RAM read interface
    // =====================================

    assign feature_addr = bin_index;


    // =====================================
    // Reference RAM write interface
    // =====================================

    assign ref_write_enable =
        resetn && (state == WRITE_FEATURE);

    assign ref_write_bird_id = audio_bird_id;
    assign ref_write_frame_id = audio_frame_id;

    assign ref_write_bin_index = bin_index;

    assign ref_write_data = feature_data;


    // =====================================
    // Initialization status
    // =====================================

    assign init_done = (state == DONE);

    assign init_error = (state == ERROR);

    assign init_busy =
        resetn && (state != DONE)
               && (state != ERROR);


    // =====================================
    // Finite state machine
    // =====================================

    always @(posedge clk) begin

        if (!resetn) begin

            state <= IDLE;

            audio_bird_id <= 2'b00;
            audio_frame_id <= 3'd0;

            bin_index <= 10'd0;

        end

        else begin

            case (state)

                // =========================
                // Begin initialization
                // =========================

                IDLE: begin

                    audio_bird_id <= 2'b00;
            audio_frame_id <= 3'd0;

                    bin_index <= 10'd0;

                    state <= START_FFT;

                end


                // =========================
                // Start FFT processor
                // =========================

                START_FFT: begin

                    state <= START_AUDIO;

                end


                // =========================
                // Start reference audio
                // =========================

                START_AUDIO: begin

                    state <= WAIT_FFT;

                end


                // =========================
                // Wait for completed FFT
                // =========================

                WAIT_FFT: begin

                    if (fft_done) begin

                        state <= START_SPECTRUM;

                    end

                end


                // =========================
                // Start spectrum extraction
                // =========================

                START_SPECTRUM: begin

                    state <= WAIT_SPECTRUM;

                end


                // =========================
                // Wait for power spectrum
                // =========================

                WAIT_SPECTRUM: begin

                    if (spectrum_done) begin

                        state <= START_NORM;

                    end

                end


                // =========================
                // Start normalization
                // =========================

                START_NORM: begin

                    state <= WAIT_NORM;

                end


                // =========================
                // Wait for normalization
                // =========================

                WAIT_NORM: begin

                    if (normalization_done) begin

                        if (normalization_silence)
                            state <= ERROR;

                        else begin

                            bin_index <= 10'd0;

                            state <= READ_FEATURE;

                        end

                    end

                end


                // =========================
                // Read normalized feature
                // =========================

                READ_FEATURE: begin

                    // Wait for synchronous
                    // feature RAM output

                    state <= WRITE_FEATURE;

                end


                // =========================
                // Store reference feature
                // =========================

                WRITE_FEATURE: begin

                    if (bin_index == 10'd512) begin

                        state <= NEXT_BIRD;

                    end

                    else begin

                        bin_index <=
                            bin_index + 1'b1;

                        state <= READ_FEATURE;

                    end

                end


                // =========================
                // Select next reference bird
                // =========================

                NEXT_BIRD: begin

                    if (audio_frame_id != 3'd7) begin
                        audio_frame_id <= audio_frame_id + 1'b1;
                        bin_index <= 10'd0;
                        state <= START_FFT;
                    end
                    else if (audio_bird_id == 2'b11) begin

                        state <= DONE;

                    end

                    else begin

                        audio_bird_id <=
                            audio_bird_id + 1'b1;
                        audio_frame_id <= 3'd0;

                        bin_index <= 10'd0;

                        state <= START_FFT;

                    end

                end


                // =========================
                // Initialization completed
                // =========================

                DONE: begin

                    state <= DONE;

                end


                // =========================
                // Invalid reference recording
                // =========================

                ERROR: begin

                    state <= ERROR;

                end


                default: begin

                    state <= IDLE;

                end

            endcase

        end

    end

endmodule
