
`default_nettype none

module reference_feature_ram (
    input wire clk,
    input wire resetn,

    // Write port
    input wire write_enable,
    input wire [1:0] write_bird_id,
    input wire [9:0] write_bin_index,
    input wire [15:0] write_data,

    // Read port
    input wire [1:0] read_bird_id,
    input wire [9:0] read_bin_index,
    output wire [15:0] read_data
);

    wire [11:0] write_id_ext, read_id_ext;
    wire [11:0] write_addr, read_addr;

    wire write_valid, read_valid, ram_wren;
    wire [15:0] ram_q;

    reg read_valid_d;


    // Extend bird IDs to 12 bits
    assign write_id_ext = {10'd0, write_bird_id};
    assign read_id_ext = {10'd0, read_bird_id};


    // Check valid frequency bin
    assign write_valid = (write_bin_index <= 10'd512);
    assign read_valid = (read_bin_index <= 10'd512);


    // Calculate physical write address
    assign write_addr = (write_id_ext << 9)
                        + write_id_ext
                        + {2'b00, write_bin_index};


    // Calculate physical read address
    assign read_addr = read_valid ?
                       ((read_id_ext << 9)
                       + read_id_ext
                       + {2'b00, read_bin_index})
                       : 12'd0;


    // Prevent invalid writes
    assign ram_wren = resetn && write_enable
                      && write_valid;


    // Quartus-generated RAM IP
    reference_feature_ram_ip RAM (
        .clock(clk),
        .wraddress(write_addr),
        .rdaddress(read_addr),
        .data(write_data),
        .wren(ram_wren),
        .q(ram_q)
    );


    // Synchronize validity with RAM read latency
    always @(posedge clk) begin
        if (!resetn)
            read_valid_d <= 1'b0;
        else
            read_valid_d <= read_valid;
    end


    // Output reference feature
    assign read_data = read_valid_d ? ram_q : 16'd0;

endmodule

`default_nettype wire
