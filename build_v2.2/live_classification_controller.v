module live_classification_controller #(

    // Initial experimental thresholds
    parameter [54:0] SILENCE_THRESHOLD = 55'd1000000,
    parameter [25:0] DISTANCE_THRESHOLD = 26'd1000000

)(

    input clk,
    input resetn,

    // Reference initialization status
    input init_done,
    input init_error,

    // Live audio capture interface
    output wire audio_start,
    input audio_frame_ready,
    input audio_done,

    // FFT interface
    output wire fft_start,
    input fft_done,

    // Power spectrum interface
    output wire spectrum_start,
    input spectrum_done,
    input [54:0] max_power,

    // Normalization interface
    output wire normalization_start,
    input normalization_done,

    // Classifier interface
    output wire classifier_start,
    input classifier_done,
    input classifier_result_valid,
    input [1:0] classifier_bird_id,
    input [25:0] best_distance,

    // VGA display interface
    output reg [1:0] display_bird_id,
    output reg display_valid,
    output reg result_update,

    // Controller status
    output wire busy,
    output wire error
);

    // FSM states
    localparam WAIT_INIT        = 4'd0;
    localparam START_AUDIO      = 4'd1;
    localparam WAIT_AUDIO       = 4'd2;
    localparam START_FFT        = 4'd3;
    localparam WAIT_FFT         = 4'd4;
    localparam START_SPECTRUM   = 4'd5;
    localparam WAIT_SPECTRUM    = 4'd6;
    localparam START_NORM       = 4'd7;
    localparam WAIT_NORM        = 4'd8;
    localparam START_CLASSIFIER = 4'd9;
    localparam WAIT_CLASSIFIER  = 4'd10;
    localparam UPDATE_DISPLAY   = 4'd11;
    localparam ERROR            = 4'd12;
    localparam CHECK_SOUND      = 4'd13;
    localparam REJECT_SOUND     = 4'd14;

    reg [3:0] state;


    // Enable live operation
    wire live_enabled;

    assign live_enabled =
        resetn && init_done && !init_error;


    // Generate one-clock start pulses
    assign audio_start =
        live_enabled && (state == START_AUDIO);

    assign fft_start =
        live_enabled && (state == START_FFT);

    assign spectrum_start =
        live_enabled && (state == START_SPECTRUM);

    assign normalization_start =
        live_enabled && (state == START_NORM);

    assign classifier_start =
        live_enabled && (state == START_CLASSIFIER);


    // Controller status
    assign busy =
        live_enabled &&
        (state != WAIT_INIT) &&
        (state != ERROR);

    assign error =
        init_error || (state == ERROR);


    // Main finite state machine
    always @(posedge clk) begin

        if (!resetn) begin

            state <= WAIT_INIT;

            display_bird_id <= 2'b00;
            display_valid   <= 1'b0;
            result_update   <= 1'b0;

        end

        else begin

            result_update <= 1'b0;

            if (init_error) begin

                state <= ERROR;
                display_valid <= 1'b0;

            end

            else begin

                case (state)

                    WAIT_INIT: begin

                        if (init_done)
                            state <= START_AUDIO;

                    end


                    START_AUDIO: begin

                        state <= WAIT_AUDIO;

                    end


                    WAIT_AUDIO: begin

                        if (audio_frame_ready)
                            state <= START_FFT;

                    end


                    START_FFT: begin

                        state <= WAIT_FFT;

                    end


                    WAIT_FFT: begin

                        if (audio_done && fft_done)
                            state <= START_SPECTRUM;

                    end


                    START_SPECTRUM: begin

                        state <= WAIT_SPECTRUM;

                    end


                    WAIT_SPECTRUM: begin

                        if (spectrum_done)
                            state <= CHECK_SOUND;

                    end


                    // Detect silence or weak sound
                    CHECK_SOUND: begin

                        if ((max_power == 55'd0) ||
                            (max_power < SILENCE_THRESHOLD)) begin

                            state <= REJECT_SOUND;

                        end

                        else begin

                            state <= START_NORM;

                        end

                    end


                    START_NORM: begin

                        state <= WAIT_NORM;

                    end


                    WAIT_NORM: begin

                        if (normalization_done)
                            state <= START_CLASSIFIER;

                    end


                    START_CLASSIFIER: begin

                        state <= WAIT_CLASSIFIER;

                    end


                    WAIT_CLASSIFIER: begin

                        if (classifier_done)
                            state <= UPDATE_DISPLAY;

                    end


                    // Accept or reject classification
                    UPDATE_DISPLAY: begin

                        if (classifier_result_valid &&
                            (best_distance <= DISTANCE_THRESHOLD)) begin

                            display_bird_id <=
                                classifier_bird_id;

                            display_valid <= 1'b1;

                        end

                        else begin

                            // Unidentified sound
                            display_valid <= 1'b0;

                        end

                        result_update <= 1'b1;

                        state <= START_AUDIO;

                    end


                    // Silence or insufficient sound
                    REJECT_SOUND: begin

                        display_valid <= 1'b0;
                        result_update <= 1'b1;

                        state <= START_AUDIO;

                    end


                    ERROR: begin

                        state <= ERROR;
                        display_valid <= 1'b0;

                    end


                    default: begin

                        state <= WAIT_INIT;
                        display_valid <= 1'b0;

                    end

                endcase

            end

        end

    end

endmodule
