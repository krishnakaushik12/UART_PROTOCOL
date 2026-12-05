module uart_rx (
    input clk,
    input reset,
    input tick,
    input rx,
    output reg [7:0] data_out,
    output reg done,
    output reg framing_error
);

localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;

reg [1:0] state;
reg [3:0] tick_count;
reg [2:0] bit_index;
reg [7:0] shift;
reg rx_meta, rx_sync;

always @(posedge clk) begin
    rx_meta <= rx;
    rx_sync <= rx_meta;
end

always @(posedge clk) begin
    if (reset) begin
        state <= IDLE;
        tick_count <= 0;
        bit_index <= 0;
        shift <= 0;
        data_out <= 0;
        done <= 0;
        framing_error <= 0;
    end else begin
        done <= 0;
        case (state)
            IDLE: begin
                if (rx_sync == 0) begin
                    tick_count <= 0;
                    state <= START;
                end
            end

            START: begin
                if (tick) begin
                    if (tick_count == 7) begin
                        if (rx_sync == 0) begin
                            tick_count <= 0;
                            bit_index <= 0;
                            state <= DATA;
                        end else
                            state <= IDLE;
                    end else
                        tick_count <= tick_count + 1;
                end
            end

            DATA: begin
                if (tick) begin
                    if (tick_count == 15) begin
                        tick_count <= 0;
                        shift <= {rx_sync, shift[7:1]};
                        if (bit_index == 7)
                            state <= STOP;
                        else
                            bit_index <= bit_index + 1;
                    end else
                        tick_count <= tick_count + 1;
                end
            end

            STOP: begin
                if (tick) begin
                    if (tick_count == 15) begin
                        data_out <= shift;
                        done <= 1;
                        framing_error <= ~rx_sync;
                        state <= IDLE;
                    end else
                        tick_count <= tick_count + 1;
                end
            end
        endcase
    end
end

endmodule
