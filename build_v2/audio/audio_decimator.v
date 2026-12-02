
module audio_decimator (
    input clk,
    input resetn,

    // Input from bird_audio_controller
    input signed [31:0] audio_in,
    input sample_valid_in,

    // Output to audio_input
    output reg signed [15:0] audio_out,
    output reg sample_valid_out
);

    localparam TAPS = 63;

    // Convert 32-bit PCM to signed 16-bit PCM
    wire signed [15:0] sample_in;

    assign sample_in = $signed(audio_in[31:16]);

    // Previous audio samples
    reg signed [15:0] history [0:61];

    // Decimation counter: 0, 1, 2
    reg [1:0] decimation_count;

    // Number of previous samples received
    reg [5:0] fill_count;

    integer i;


    // Symmetric FIR coefficients (Q1.15)
    function signed [15:0] coefficient;

        input integer index;

        begin

            case (index)

                 0: coefficient =  16'sd25;
                 1: coefficient =  16'sd11;
                 2: coefficient = -16'sd14;
                 3: coefficient = -16'sd36;
                 4: coefficient = -16'sd38;
                 5: coefficient = -16'sd7;
                 6: coefficient =  16'sd45;
                 7: coefficient =  16'sd83;
                 8: coefficient =  16'sd67;
                 9: coefficient = -16'sd16;
                10: coefficient = -16'sd122;
                11: coefficient = -16'sd170;
                12: coefficient = -16'sd92;
                13: coefficient =  16'sd94;
                14: coefficient =  16'sd273;
                15: coefficient =  16'sd292;
                16: coefficient =  16'sd76;
                17: coefficient = -16'sd276;
                18: coefficient = -16'sd525;
                19: coefficient = -16'sd430;
                20: coefficient =  16'sd46;
                21: coefficient =  16'sd648;
                22: coefficient =  16'sd934;
                23: coefficient =  16'sd559;
                24: coefficient = -16'sd426;
                25: coefficient = -16'sd1473;
                26: coefficient = -16'sd1762;
                27: coefficient = -16'sd650;
                28: coefficient =  16'sd1890;
                29: coefficient =  16'sd5121;
                30: coefficient =  16'sd7822;
                31: coefficient =  16'sd8870;

                default: coefficient = 16'sd0;

            endcase

        end

    endfunction


    // FIR products and balanced addition tree
    wire signed [39:0] sum_tree [0:62];

    genvar k;

    generate

        for (k = 0; k < 31; k = k + 1)
        begin : FIR_PAIR

            wire signed [15:0] sample_a;
            wire signed [15:0] sample_b;

            wire signed [16:0] pair_sum;
            wire signed [32:0] product;

            localparam signed [15:0] COEFF =
                coefficient(k);

            if (k == 0) begin

                assign sample_a = sample_in;

            end

            else begin

                assign sample_a = history[k-1];

            end

            assign sample_b = history[61-k];

            // Sign extend before addition
            assign pair_sum =
                $signed({sample_a[15], sample_a}) +
                $signed({sample_b[15], sample_b});

            assign product = pair_sum * COEFF;

            assign sum_tree[31+k] = product;

        end

    endgenerate


    // Center coefficient of the symmetric FIR
    wire signed [31:0] center_product;

    assign center_product =
        $signed(history[30]) * 16'sd8870;

    assign sum_tree[62] = center_product;


    // Balanced summation tree
    genvar j;

    generate

        for (j = 0; j < 31; j = j + 1)
        begin : ADD_TREE

            assign sum_tree[j] =
                sum_tree[2*j+1] +
                sum_tree[2*j+2];

        end

    endgenerate


    // Remove Q1.15 fractional scaling
    wire signed [39:0] filtered_sample;

    assign filtered_sample =
        sum_tree[0] >>> 15;


    // Sequential processing
    always @(posedge clk) begin

        if (!resetn) begin

            decimation_count <= 2'd0;
            fill_count <= 6'd0;

            audio_out <= 16'sd0;
            sample_valid_out <= 1'b0;

            for (i = 0; i < 62; i = i + 1) begin

                history[i] <= 16'sd0;

            end

        end

        else begin

            // Default: no new output sample
            sample_valid_out <= 1'b0;

            if (sample_valid_in) begin

                // Shift previous audio samples
                for (i = 61; i > 0; i = i - 1) begin

                    history[i] <= history[i-1];

                end

                history[0] <= sample_in;


                // Wait until filter history is filled
                if (fill_count < 6'd62) begin

                    fill_count <= fill_count + 6'd1;

                end


                // Output one sample for every
                // three valid input samples
                if (decimation_count == 2'd2) begin

                    decimation_count <= 2'd0;

                    if (fill_count == 6'd62) begin

                        // Prevent signed overflow
                        if (filtered_sample > 40'sd32767) begin

                            audio_out <= 16'sd32767;

                        end

                        else if (filtered_sample < -40'sd32768) begin

                            audio_out <= 16'sh8000;

                        end

                        else begin

                            audio_out <= filtered_sample[15:0];

                        end

                        sample_valid_out <= 1'b1;

                    end

                end

                else begin

                    decimation_count <=
                        decimation_count + 2'd1;

                end

            end

        end

    end

endmodule
