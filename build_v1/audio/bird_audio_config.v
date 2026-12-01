
module bird_audio_config (
    input clk,
    input resetn,

    // Physical I2C pins
    output FPGA_I2C_SCLK,
    inout  FPGA_I2C_SDAT
);

    // Configure the existing audio codec
    avconf #(
        .USE_MIC_INPUT   (1'b1),
        .AUD_DATA_FORMAT (9'd77),
        .AUD_SAMPLE_CTRL (9'd0),

        .CLK_Freq        (50000000),
        .I2C_Freq        (20000),

        .LUT_SIZE        (10)

    ) codec_config (

        .CLOCK_50        (clk),
        .reset           (~resetn),

        .FPGA_I2C_SCLK    (FPGA_I2C_SCLK),
        .FPGA_I2C_SDAT    (FPGA_I2C_SDAT)

    );

endmodule
