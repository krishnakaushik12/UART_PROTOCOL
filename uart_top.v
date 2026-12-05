module uart_top #(
    parameter CLK_FREQ = 100000000,
    parameter BAUD = 115200
)(
    input clk,
    input reset,
    input start,
    input [7:0] data_in,
    input rx,
    output tx,
    output busy,
    output [7:0] data_out,
    output done,
    output framing_error
);

wire tick;

baud_gen #(.CLK_FREQ(CLK_FREQ), .BAUD(BAUD)) baud_generator (
    .clk(clk),
    .reset(reset),
    .tick(tick)
);

uart_tx transmitter (
    .clk(clk),
    .reset(reset),
    .tick(tick),
    .start(start),
    .data_in(data_in),
    .tx(tx),
    .busy(busy)
);

uart_rx receiver (
    .clk(clk),
    .reset(reset),
    .tick(tick),
    .rx(rx),
    .data_out(data_out),
    .done(done),
    .framing_error(framing_error)
);

endmodule
