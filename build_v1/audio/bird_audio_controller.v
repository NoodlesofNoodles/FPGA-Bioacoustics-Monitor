
module bird_audio_controller (
    input clk,
    input resetn,

    // Physical audio codec interface
    input AUD_ADCDAT,

    inout AUD_BCLK,
    inout AUD_ADCLRCK,
    inout AUD_DACLRCK,

    output AUD_XCK,
    output AUD_DACDAT,

    // Digital audio output
    output reg signed [31:0] audio_sample,
    output reg sample_valid
);

    // Original audio controller outputs
    wire [31:0] left_audio;
    wire [31:0] right_audio;

    wire audio_in_available;
    wire read_audio_in;

    // Continuously read available microphone samples
    assign read_audio_in =
        resetn && audio_in_available;


    // Original UofT audio controller
    Audio_Controller audio_core (

        .CLOCK_50 (clk),
        .reset (~resetn),

        // Audio input control
        .clear_audio_in_memory (1'b0),
        .read_audio_in (read_audio_in),

        // Disable audio playback
        .clear_audio_out_memory (1'b0),
        .left_channel_audio_out (32'd0),
        .right_channel_audio_out (32'd0),
        .write_audio_out (1'b0),

        // Physical audio codec pins
        .AUD_ADCDAT (AUD_ADCDAT),
        .AUD_BCLK (AUD_BCLK),
        .AUD_ADCLRCK (AUD_ADCLRCK),
        .AUD_DACLRCK (AUD_DACLRCK),

        // Received audio
        .left_channel_audio_in (left_audio),
        .right_channel_audio_in (right_audio),
        .audio_in_available (audio_in_available),

        // Unused playback status
        .audio_out_allowed (),

        // Codec clock and output
        .AUD_XCK (AUD_XCK),
        .AUD_DACDAT (AUD_DACDAT)
    );


    // Capture microphone samples
    always @(posedge clk) begin

        if (!resetn) begin

            audio_sample <= 32'sd0;
            sample_valid <= 1'b0;

        end

        else begin

            // Default: no new sample
            sample_valid <= 1'b0;

            if (read_audio_in) begin

                // Use the left audio channel
                audio_sample <= $signed(left_audio);

                // Indicate a newly received sample
                sample_valid <= 1'b1;

            end

        end

    end

endmodule
