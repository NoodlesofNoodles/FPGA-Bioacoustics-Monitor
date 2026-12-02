
module image_rom_wrapper (
    input clock,
    input [14:0] address,

    output wire [8:0] pix0,
    output wire [8:0] pix1,
    output wire [8:0] pix2,
    output wire [8:0] pix3
);

    // Red-tailed Hawk
    image_rom ROM0 (
        .address (address),
        .clock   (clock),
        .q       (pix0)
    );

    // Black-capped Chickadee
    image_rom1 ROM1 (
        .address (address),
        .clock   (clock),
        .q       (pix1)
    );

    // Northern Cardinal
    image_rom2 ROM2 (
        .address (address),
        .clock   (clock),
        .q       (pix2)
    );

    // Great Horned Owl
    image_rom3 ROM3 (
        .address (address),
        .clock   (clock),
        .q       (pix3)
    );

endmodule
