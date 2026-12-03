`default_nettype none

module build_v1_top (
    input wire CLOCK_50,
    input wire [3:0] KEY,
    output wire [9:0] LEDR,

    // WM8731 audio codec
    input wire AUD_ADCDAT,
    inout wire AUD_BCLK,
    inout wire AUD_ADCLRCK,
    inout wire AUD_DACLRCK,
    output wire AUD_XCK,
    output wire AUD_DACDAT,
    output wire FPGA_I2C_SCLK,
    inout wire FPGA_I2C_SDAT,

    // VGA monitor
    output wire [7:0] VGA_R,
    output wire [7:0] VGA_G,
    output wire [7:0] VGA_B,
    output wire VGA_HS,
    output wire VGA_VS,
    output wire VGA_BLANK_N,
    output wire VGA_SYNC_N,
    output wire VGA_CLK
);

    // 1. Reset: asynchronous assertion, synchronous release
    reg [1:0] reset_sync;
    always @(posedge CLOCK_50 or negedge KEY[0]) begin
        if (!KEY[0])
            reset_sync <= 2'b00;
        else
            reset_sync <= {reset_sync[0], 1'b1};
    end
    wire resetn = reset_sync[1];

    // 2. Reference initialization signals
    wire init_busy, init_done, init_error;
    wire [1:0] init_audio_bird_id;
    wire [2:0] init_audio_frame_id, ref_write_frame_id, ref_read_frame_id;
    wire init_audio_start, init_fft_start;
    wire init_spectrum_start, init_norm_start;
    wire [9:0] init_feature_addr;
    wire ref_write_enable;
    wire [1:0] ref_write_bird_id;
    wire [9:0] ref_write_bin_index;
    wire [15:0] ref_write_data;

    // 3. Reference audio ROM interface
    wire [14:0] rom_address;
    wire [1:0] rom_bird_id;
    wire [31:0] rom_data;
    wire signed [15:0] ref_sample;
    wire ref_valid, ref_ready, ref_audio_busy, ref_audio_done;

    // 4. Live microphone interface
    wire signed [31:0] raw_audio;
    wire raw_valid;
    wire signed [15:0] filtered_audio;
    wire filtered_valid;
    wire signed [15:0] mic_sample;
    wire mic_valid, mic_ready;
    wire mic_start, mic_busy, mic_frame_ready, mic_done;

    // 5. Shared FFT interface
    wire live_fft_start, live_spectrum_start, live_norm_start;
    wire fft_start, spectrum_start, normalization_start;
    wire signed [15:0] fft_sample;
    wire fft_valid, fft_ready, fft_done;
    wire [9:0] fft_result_addr;
    wire signed [26:0] fft_real, fft_imag;

    // 6. Shared spectrum and feature interfaces
    wire spectrum_done, normalization_done, normalization_silence;
    wire [9:0] spectrum_addr;
    wire [54:0] spectrum_data, max_power;
    wire [9:0] feature_addr, classifier_feature_addr;
    wire [15:0] feature_data;

    // 7. Classifier and display interfaces
    wire classifier_start, classifier_done, classifier_result_valid;
    wire [1:0] classifier_bird_id;
    wire [25:0] best_distance;
    wire [1:0] ref_read_bird_id;
    wire [9:0] ref_read_bin_index;
    wire [15:0] ref_read_data;
    wire [1:0] display_bird_id;
    wire display_valid, result_update, live_busy, live_error;

    // 8. Shared resource arbitration
    // Reference controller owns the pipeline until init_done.
    assign fft_start = resetn && !init_error &&
                       (init_done ? live_fft_start : init_fft_start);
    assign spectrum_start = resetn && !init_error &&
                            (init_done ? live_spectrum_start : init_spectrum_start);
    assign normalization_start = resetn && !init_error &&
                                 (init_done ? live_norm_start : init_norm_start);
    assign feature_addr = init_done ? classifier_feature_addr : init_feature_addr;

    // 9. Audio codec setup and continuous microphone reception
    bird_audio_config AUDIO_CONFIG (
        .clk(CLOCK_50), .resetn(resetn),
        .FPGA_I2C_SCLK(FPGA_I2C_SCLK), .FPGA_I2C_SDAT(FPGA_I2C_SDAT)
    );

    bird_audio_controller AUDIO_CONTROLLER (
        .clk(CLOCK_50), .resetn(resetn),
        .AUD_ADCDAT(AUD_ADCDAT), .AUD_BCLK(AUD_BCLK),
        .AUD_ADCLRCK(AUD_ADCLRCK), .AUD_DACLRCK(AUD_DACLRCK),
        .AUD_XCK(AUD_XCK), .AUD_DACDAT(AUD_DACDAT),
        .audio_sample(raw_audio), .sample_valid(raw_valid)
    );

    audio_decimator DECIMATOR (
        .clk(CLOCK_50), .resetn(resetn),
        .audio_in(raw_audio), .sample_valid_in(raw_valid),
        .audio_out(filtered_audio), .sample_valid_out(filtered_valid)
    );

    audio_input MIC_INPUT (
        .clk(CLOCK_50), .resetn(resetn), .start(mic_start),
        .audio_in(filtered_audio), .sample_valid_in(filtered_valid),
        .audio_sample(mic_sample), .sample_valid(mic_valid),
        .sample_ready(mic_ready), .busy(mic_busy),
        .frame_ready(mic_frame_ready), .done(mic_done)
    );

    // 10. Stored reference recordings
    audio_rom AUDIO_ROM (
        .clk(CLOCK_50), .bird_id(rom_bird_id),
        .address(rom_address), .audio_data(rom_data)
    );

    audio_rom_controller REF_AUDIO (
        .clk(CLOCK_50), .resetn(resetn),
        .start(init_audio_start), .bird_id(init_audio_bird_id),
        .frame_id(init_audio_frame_id),
        .rom_address(rom_address), .rom_bird_id(rom_bird_id),
        .rom_data(rom_data), .audio_sample(ref_sample),
        .sample_valid(ref_valid), .sample_ready(ref_ready),
        .busy(ref_audio_busy), .done(ref_audio_done)
    );

    audio_source_mux SOURCE_MUX (
        .select_mic(init_done),
        .ref_sample(ref_sample), .ref_valid(ref_valid), .ref_ready(ref_ready),
        .mic_sample(mic_sample), .mic_valid(mic_valid), .mic_ready(mic_ready),
        .fft_sample(fft_sample), .fft_valid(fft_valid), .fft_ready(fft_ready)
    );

    // 11. Shared signal-processing pipeline
    fft_top FFT (
        .clk(CLOCK_50), .resetn(resetn), .start(fft_start),
        .audio_sample(fft_sample), .sample_valid(fft_valid),
        .sample_ready(fft_ready), .result_addr(fft_result_addr),
        .result_real(fft_real), .result_imag(fft_imag), .done(fft_done)
    );

    spectrum_controller SPECTRUM (
        .clk(CLOCK_50), .resetn(resetn), .start(spectrum_start),
        .fft_done(fft_done), .fft_result_addr(fft_result_addr),
        .fft_real(fft_real), .fft_imag(fft_imag),
        .spectrum_addr(spectrum_addr), .spectrum_data(spectrum_data),
        .max_power(max_power), .done(spectrum_done)
    );

    normalization NORMALIZER (
        .clk(CLOCK_50), .resetn(resetn), .start(normalization_start),
        .spectrum_done(spectrum_done), .spectrum_data(spectrum_data),
        .max_power(max_power), .spectrum_addr(spectrum_addr),
        .feature_addr(feature_addr), .feature_data(feature_data),
        .done(normalization_done), .silence(normalization_silence)
    );

    // 12. Reference feature storage and startup controller
    reference_feature_ram REF_FEATURES (
        .clk(CLOCK_50), .resetn(resetn),
        .write_enable(ref_write_enable && !init_done && !init_error),
        .write_bird_id(ref_write_bird_id), .write_frame_id(ref_write_frame_id),
        .write_bin_index(ref_write_bin_index), .write_data(ref_write_data),
        .read_bird_id(ref_read_bird_id), .read_frame_id(ref_read_frame_id), .read_bin_index(ref_read_bin_index),
        .read_data(ref_read_data)
    );

    reference_init_controller REF_INIT (
        .clk(CLOCK_50), .resetn(resetn),
        .audio_bird_id(init_audio_bird_id), .audio_start(init_audio_start),
        .audio_frame_id(init_audio_frame_id),
        .fft_start(init_fft_start), .fft_done(fft_done),
        .spectrum_start(init_spectrum_start), .spectrum_done(spectrum_done),
        .normalization_start(init_norm_start),
        .normalization_done(normalization_done),
        .normalization_silence(normalization_silence),
        .feature_addr(init_feature_addr), .feature_data(feature_data),
        .ref_write_enable(ref_write_enable), .ref_write_bird_id(ref_write_bird_id),
        .ref_write_frame_id(ref_write_frame_id), .ref_write_bin_index(ref_write_bin_index), .ref_write_data(ref_write_data),
        .init_busy(init_busy), .init_done(init_done), .init_error(init_error)
    );

    // 13. Bird classifier
    classifier BIRD_CLASSIFIER (
        .clk(CLOCK_50), .resetn(resetn), .start(classifier_start),
        .init_done(init_done), .normalization_done(normalization_done),
        .normalization_silence(normalization_silence),
        .feature_addr(classifier_feature_addr), .feature_data(feature_data),
        .ref_read_bird_id(ref_read_bird_id), .ref_read_frame_id(ref_read_frame_id),
        .ref_read_bin_index(ref_read_bin_index), .ref_read_data(ref_read_data),
        .bird_id(classifier_bird_id), .best_distance(best_distance),
        .done(classifier_done), .result_valid(classifier_result_valid)
    );

    // 14. Continuous live classification controller

live_classification_controller #(

    .SILENCE_THRESHOLD  (55'd1000000000000),
    .DISTANCE_THRESHOLD (26'd1000000)

) LIVE_CTRL (

    .clk                     (CLOCK_50),
    .resetn                  (resetn),

    .init_done               (init_done),
    .init_error              (init_error),

    .audio_start             (mic_start),
    .audio_frame_ready       (mic_frame_ready),
    .audio_done              (mic_done),

    .fft_start               (live_fft_start),
    .fft_done                (fft_done),

    .spectrum_start          (live_spectrum_start),
    .spectrum_done           (spectrum_done),
    .max_power               (max_power),

    .normalization_start     (live_norm_start),
    .normalization_done      (normalization_done),

    .classifier_start        (classifier_start),
    .classifier_done         (classifier_done),
    .classifier_result_valid (classifier_result_valid),
    .classifier_bird_id      (classifier_bird_id),
    .best_distance           (best_distance),

    .display_bird_id         (display_bird_id),
    .display_valid           (display_valid),
    .result_update           (result_update),

    .busy                    (live_busy),
    .error                   (live_error)

);


    // 15. VGA display wrapper
    bird_vga_display DISPLAY (
        .clk(CLOCK_50), .resetn(resetn),
        .display_bird_id(final_bird), .display_valid(1),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_HS(VGA_HS), .VGA_VS(VGA_VS), .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N), .VGA_CLK(VGA_CLK)
    );
	localparam IDLE       = 3'd0;
	localparam INIT       = 3'd1;
	localparam WAIT       = 3'd2;
	localparam DO_DISPLAY = 3'd3;

	reg [2:0] state;
	reg [11:0] votes [0:3];
	reg [1:0] final_bird;
	reg [11:0] most_votes;
	reg       can_display;
	integer   i;

	// --- synchronize keys ---
	reg [1:0] k1_sync, k2_sync;
	always @(posedge CLOCK_50) begin
		 k1_sync <= {k1_sync[0], ~KEY[1]};
		 k2_sync <= {k2_sync[0], ~KEY[2]};
	end
	wire record_start = k1_sync[1];
	wire record_stop  = k2_sync[1];

	// --- edge-detect result_update (drop if it's already a 1-cycle pulse) ---
	reg result_update_d;
	always @(posedge CLOCK_50) result_update_d <= result_update;
	wire new_result = result_update & ~result_update_d;

	// --- combinational argmax ---
	reg [1:0] best_id;
	reg [11:0] best_cnt;
	always @(*) begin
		 best_id  = 2'd0;
		 best_cnt = votes[0];
		 for (i = 1; i < 4; i = i + 1)
			  if (votes[i] > best_cnt) begin
					best_cnt = votes[i];
					best_id  = i[1:0];
			  end
	end

	// --- FSM ---
	always @(posedge CLOCK_50) begin
		 if (!resetn) begin
			  state       <= IDLE;
			  votes[0]    <= 12'd0;
			  votes[1]    <= 12'd0;
			  votes[2]    <= 12'd0;
			  votes[3]    <= 12'd0;
			  can_display <= 1'b0;
			  final_bird  <= 2'd0;
			  most_votes  <= 12'd0;
		 end
		 else begin
			  case (state)
					IDLE: if (record_start) state <= INIT;

					INIT: begin
						 votes[0]    <= 12'd0;
						 votes[1]    <= 12'd0;
						 votes[2]    <= 12'd0;
						 votes[3]    <= 12'd0;
						 can_display <= 1'b0;
						 state       <= WAIT;
					end

					WAIT: begin
						 if (record_stop)
							  state <= DO_DISPLAY;
						 else if (new_result && display_valid && votes[display_bird_id] != 12'hFFF)
								votes[display_bird_id] <= votes[display_bird_id] + 12'd1;
					end

					DO_DISPLAY: begin
						final_bird  <= best_id;
						most_votes  <= best_cnt;
						can_display <= 1'b1;
						 //if (best_cnt == 12'd0)
							 // can_display <= 1'b0;
						 //else begin
							  
						 //end
						 state <= IDLE;
					end

					default: state <= IDLE;
			  endcase
		 end
	end
    // 16. Debug LEDs (level signals, not one-cycle pulses)
    assign LEDR[1:0] = display_bird_id;
    assign LEDR[3:2] = final_bird;
    //assign LEDR[3] = init_busy;
    assign LEDR[4] = can_display;
    assign LEDR[5] = init_error || live_error;
    assign LEDR[6] = mic_busy;
    assign LEDR[7] = fft_done;
    assign LEDR[8] = display_valid;
    assign LEDR[9] = live_busy;

endmodule
`default_nettype wire
