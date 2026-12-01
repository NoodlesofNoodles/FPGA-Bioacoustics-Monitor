
module audio_rom (
    input clk,
    input [1:0] bird_id,
    input [14:0] address,

    output reg [31:0] audio_data
);

    localparam HAWK_DEPTH      = 12841;
    localparam CHICKADEE_DEPTH = 14907;
    localparam CARDINAL_DEPTH  = 26974;
    localparam OWL_DEPTH       = 19641;

    // ROM outputs
    wire [31:0] hawk_data;
    wire [31:0] chickadee_data;
    wire [31:0] cardinal_data;
    wire [31:0] owl_data;

    // Safe ROM addresses
    wire [13:0] hawk_addr;
    wire [13:0] chickadee_addr;
    wire [14:0] cardinal_addr;
    wire [14:0] owl_addr;

    assign hawk_addr =
        (address < HAWK_DEPTH) ?
        address[13:0] : 14'd0;

    assign chickadee_addr =
        (address < CHICKADEE_DEPTH) ?
        address[13:0] : 14'd0;

    assign cardinal_addr =
        (address < CARDINAL_DEPTH) ?
        address : 15'd0;

    assign owl_addr =
        (address < OWL_DEPTH) ?
        address : 15'd0;


    // Red-tailed Hawk
    audio_rom_ip ROM0 (
        .address (hawk_addr),
        .clock   (clk),
        .q       (hawk_data)
    );


    // Black-capped Chickadee
    audio_rom1_ip ROM1 (
        .address (chickadee_addr),
        .clock   (clk),
        .q       (chickadee_data)
    );


    // Northern Cardinal
    audio_rom2_ip ROM2 (
        .address (cardinal_addr),
        .clock   (clk),
        .q       (cardinal_data)
    );


    // Great Horned Owl
    audio_rom3_ip ROM3 (
        .address (owl_addr),
        .clock   (clk),
        .q       (owl_data)
    );


    // Compensate for ROM read latency
    reg [1:0] bird_id_d;

    reg hawk_valid;
    reg chickadee_valid;
    reg cardinal_valid;
    reg owl_valid;

    always @(posedge clk) begin

        bird_id_d <= bird_id;

        hawk_valid <= (address < HAWK_DEPTH);

        chickadee_valid <=
            (address < CHICKADEE_DEPTH);

        cardinal_valid <=
            (address < CARDINAL_DEPTH);

        owl_valid <= (address < OWL_DEPTH);

    end


    // Select the appropriate audio recording
    always @(*) begin

        case (bird_id_d)

            2'b00:
                audio_data = hawk_valid ?
                             hawk_data : 32'd0;

            2'b01:
                audio_data = chickadee_valid ?
                             chickadee_data : 32'd0;

            2'b10:
                audio_data = cardinal_valid ?
                             cardinal_data : 32'd0;

            2'b11:
                audio_data = owl_valid ?
                             owl_data : 32'd0;

            default:
                audio_data = 32'd0;

        endcase

    end

endmodule
