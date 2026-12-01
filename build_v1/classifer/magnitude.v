
module magnitude #(
    parameter DATA_WIDTH = 27
)(
    input clk,
    input resetn,
    input valid_in,

    // Complex FFT input
    input signed [DATA_WIDTH-1:0] real_in,
    input signed [DATA_WIDTH-1:0] imag_in,

    // Power spectrum output
    output reg [2*DATA_WIDTH:0] power,
    output reg valid_out
);

    // Intermediate squared values
    reg [2*DATA_WIDTH-1:0] real_sq;
    reg [2*DATA_WIDTH-1:0] imag_sq;

    reg valid_stage1;

    always @(posedge clk) begin

        if (!resetn) begin

            real_sq <= 0;
            imag_sq <= 0;

            power <= 0;

            valid_stage1 <= 0;
            valid_out <= 0;

        end

        else begin

            // Stage 1: Square the FFT components
            valid_stage1 <= valid_in;

            if (valid_in) begin

                real_sq <= real_in * real_in;
                imag_sq <= imag_in * imag_in;

            end

            // Stage 2: Calculate power
            valid_out <= valid_stage1;

            if (valid_stage1) begin

                power <= {1'b0, real_sq}
                       + {1'b0, imag_sq};

            end

        end

    end

endmodule
