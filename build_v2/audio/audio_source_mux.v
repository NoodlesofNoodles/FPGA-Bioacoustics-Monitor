
module audio_source_mux (

    // Audio source selection
    input select_mic,

    // Reference audio interface
    input signed [15:0] ref_sample,
    input ref_valid,
    output wire ref_ready,

    // Microphone audio interface
    input signed [15:0] mic_sample,
    input mic_valid,
    output wire mic_ready,

    // FFT sample interface
    output wire signed [15:0] fft_sample,
    output wire fft_valid,
    input fft_ready

);

    // Select the audio sample
    assign fft_sample =
        select_mic ? mic_sample : ref_sample;

    // Select the sample validity signal
    assign fft_valid =
        select_mic ? mic_valid : ref_valid;

    // Only the selected audio source
    // receives the FFT ready signal
    assign ref_ready =
        select_mic ? 1'b0 : fft_ready;

    assign mic_ready =
        select_mic ? fft_ready : 1'b0;

endmodule
