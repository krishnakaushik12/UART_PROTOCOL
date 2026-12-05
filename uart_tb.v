`timescale 1ns / 1ps

module uart_tb;

reg clk, reset, start;
reg [7:0] data_in;
wire tx, busy, done, framing_error;
wire [7:0] data_out;
integer errors, i;

uart_top dut (
    .clk(clk),
    .reset(reset),
    .start(start),
    .data_in(data_in),
    .rx(tx),
    .tx(tx),
    .busy(busy),
    .data_out(data_out),
    .done(done),
    .framing_error(framing_error)
);

always #5 clk = ~clk;

task send_and_check;
    input [7:0] value;
    begin
        wait (!busy);
        @(posedge clk); #1;
        data_in = value;
        start = 1;
        @(posedge clk); #1;
        start = 0;
        @(posedge done);
        if (data_out !== value || framing_error) begin
            errors = errors + 1;
            $display("FAIL: sent %h, received %h", value, data_out);
        end else
            $display("PASS: sent %h, received %h", value, data_out);
    end
endtask

initial begin
    $dumpfile("uart.vcd");
    $dumpvars(0, uart_tb);
    clk = 0;
    reset = 1;
    start = 0;
    data_in = 0;
    errors = 0;
    #100 reset = 0;
    #100;

    send_and_check(8'h55);
    send_and_check(8'hAA);
    send_and_check(8'h00);
    send_and_check(8'hFF);
    send_and_check(8'h3C);

    for (i = 0; i < 5; i = i + 1)
        send_and_check($random);

    if (errors == 0)
        $display("ALL TESTS PASSED");
    else
        $display("%0d TESTS FAILED", errors);
    $finish;
end

initial begin
    #5000000;
    $display("TIMEOUT");
    $finish;
end

endmodule
