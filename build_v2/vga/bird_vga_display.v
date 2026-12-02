
module bird_vga_display (
    input clk,
    input resetn,

    // Classification result
    input [1:0] display_bird_id,
    input display_valid,

    // Physical VGA interface
    output wire [7:0] VGA_R,
    output wire [7:0] VGA_G,
    output wire [7:0] VGA_B,

    output wire VGA_HS,
    output wire VGA_VS,
    output wire VGA_BLANK_N,
    output wire VGA_SYNC_N,
    output wire VGA_CLK
);

    // Virtual switches and keys
    wire [9:0] virtual_sw;
    wire [3:0] virtual_key;

    // Unused LED output
    wire [9:0] unused_ledr;

    // Internal VGA color signals
    wire [7:0] red;
    wire [7:0] green;
    wire [7:0] blue;


    // Replace physical switches with bird ID
    assign virtual_sw = {
        8'b00000000,
        display_bird_id
    };


    // Replace physical KEY[0] with system reset
    assign virtual_key = {
        3'b111,
        resetn
    };


    // Reuse existing VGA prototype
    vga_output #(

        .RESOLUTION  ("160x120"),
        .COLOR_DEPTH (9)

    ) display_core (

        .CLOCK_50    (clk),

        .SW          (virtual_sw),
        .KEY         (virtual_key),
        .LEDR        (unused_ledr),

        .VGA_R       (red),
        .VGA_G       (green),
        .VGA_B       (blue),

        .VGA_HS      (VGA_HS),
        .VGA_VS      (VGA_VS),
        .VGA_BLANK_N (VGA_BLANK_N),
        .VGA_SYNC_N  (VGA_SYNC_N),
        .VGA_CLK     (VGA_CLK)

    );


    // Display black until classification is valid
    assign VGA_R =
        display_valid ? red : 8'd0;

    assign VGA_G =
        display_valid ? green : 8'd0;

    assign VGA_B =
        display_valid ? blue : 8'd0;

endmodule
