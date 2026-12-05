module uart_tx (
    input clk,
    input reset,
    input tick,
    input start,
    input [7:0] data_in,
    output reg tx,
    output reg busy
);

localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;

reg [1:0] state;
reg [3:0] tick_count;
reg [2:0] bit_index;
reg [7:0] shift;

always @(posedge clk) begin
    if (reset) begin
        state <= IDLE;
        tx <= 1;
        busy <= 0;
        tick_count <= 0;
        bit_index <= 0;
        shift <= 0;
    end else begin
        case (state)
            IDLE: begin
                tx <= 1;
                busy <= 0;
                if (start) begin
                    shift <= data_in;
                    busy <= 1;
                    tick_count <= 0;
                    state <= START;
                end
            end

            START: begin
                tx <= 0;
                if (tick) begin
                    if (tick_count == 15) begin
                        tick_count <= 0;
                        bit_index <= 0;
                        state <= DATA;
                    end else
                        tick_count <= tick_count + 1;
                end
            end

            DATA: begin
                tx <= shift[0];
                if (tick) begin
                    if (tick_count == 15) begin
                        tick_count <= 0;
                        shift <= {1'b0, shift[7:1]};
                        if (bit_index == 7)
                            state <= STOP;
                        else
                            bit_index <= bit_index + 1;
                    end else
                        tick_count <= tick_count + 1;
                end
            end

            STOP: begin
                tx <= 1;
                if (tick) begin
                    if (tick_count == 15)
                        state <= IDLE;
                    else
                        tick_count <= tick_count + 1;
                end
            end
        endcase
    end
end

endmodule
