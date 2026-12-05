module basys3_top (
    input clk,
    input btnC,
    input btnU,
    input [15:0] sw,
    input RsRx,
    output RsTx,
    output [15:0] led
);

wire tx, busy, done, framing_error;
wire [7:0] received_data;
wire rx_line;
wire start;

reg button_sync1 = 0, button_sync2 = 0;
reg button_stable = 0, button_previous = 0;
reg [19:0] debounce_count = 0;

always @(posedge clk) begin
    button_sync1 <= btnU;
    button_sync2 <= button_sync1;
    button_previous <= button_stable;
    if (button_sync2 != button_stable) begin
        debounce_count <= debounce_count + 1;
        if (debounce_count == 20'hFFFFF) begin
            button_stable <= button_sync2;
            debounce_count <= 0;
        end
    end else
        debounce_count <= 0;
end

assign start = button_stable & ~button_previous;
assign rx_line = sw[15] ? RsRx : tx;
assign RsTx = tx;

uart_top uart (
    .clk(clk),
    .reset(btnC),
    .start(start),
    .data_in(sw[7:0]),
    .rx(rx_line),
    .tx(tx),
    .busy(busy),
    .data_out(received_data),
    .done(done),
    .framing_error(framing_error)
);

assign led[7:0] = received_data;
assign led[13:8] = 6'b000000;
assign led[14] = busy;
assign led[15] = framing_error;

endmodule
