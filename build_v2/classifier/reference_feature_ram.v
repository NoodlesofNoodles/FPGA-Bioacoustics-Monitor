`default_nettype none
module reference_feature_ram (
    input wire clk, resetn,
    input wire write_enable,
    input wire [1:0] write_bird_id,
    input wire [2:0] write_frame_id,
    input wire [9:0] write_bin_index,
    input wire [15:0] write_data,
    input wire [1:0] read_bird_id,
    input wire [2:0] read_frame_id,
    input wire [9:0] read_bin_index,
    output wire [15:0] read_data
);
    // 32 templates x 512 ordinary bins; bin 512 is stored separately.
    reg [15:0] features [0:16383];
    reg [15:0] nyquist [0:31];
    reg [15:0] feature_q, nyquist_q;
    reg read_valid_d, read_nyquist_d;
    wire [13:0] write_addr = {write_bird_id, write_frame_id, write_bin_index[8:0]};
    wire [13:0] read_addr = {read_bird_id, read_frame_id, read_bin_index[8:0]};
    always @(posedge clk) begin
        if (resetn && write_enable && write_bin_index < 10'd512)
            features[write_addr] <= write_data;
        feature_q <= features[read_addr];
    end
    always @(posedge clk) begin
        if (resetn && write_enable && write_bin_index == 10'd512)
            nyquist[{write_bird_id,write_frame_id}] <= write_data;
        nyquist_q <= nyquist[{read_bird_id,read_frame_id}];
        if (!resetn) begin
            read_valid_d <= 1'b0;
            read_nyquist_d <= 1'b0;
        end else begin
            read_valid_d <= (read_bin_index <= 10'd512);
            read_nyquist_d <= (read_bin_index == 10'd512);
        end
    end
    assign read_data = !read_valid_d ? 16'd0 :
                       (read_nyquist_d ? nyquist_q : feature_q);
endmodule
`default_nettype wire
