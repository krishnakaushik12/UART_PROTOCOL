module baud_gen #(
    parameter CLK_FREQ = 100000000,
    parameter BAUD = 115200
)(
    input clk,
    input reset,
    output reg tick
);

localparam DIVIDER = CLK_FREQ / (BAUD * 16);

reg [15:0] count;

always @(posedge clk) begin
    if (reset) begin
        count <= 0;
        tick <= 0;
    end else if (count == DIVIDER - 1) begin
        count <= 0;
        tick <= 1;
    end else begin
        count <= count + 1;
        tick <= 0;
    end
end

endmodule
