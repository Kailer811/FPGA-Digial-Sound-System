`timescale 1ns / 1ps


module mic3(input clk, reset, ESclk, MISO, read, output SCLK, CS, new_data, output reg [11:0] audio);

localparam IDLE = 2'b00;
localparam PRE = 2'b01;
localparam WORKING = 2'b11;
localparam POST = 2'b01;


wire in_IDLE, in_PRE, in_WORKING, in_POST;
reg last_POST, stopper;

reg [2:0] clk_array; // SPI clock
reg [3:0] transaction_counter;
reg [1:0] state;
reg [12:0] rx_buff;

assign in_IDLE    = (state == IDLE);
assign in_PRE     = (state == PRE);
assign in_WORKING = (state == WORKING);
assign in_POST    = (state == POST);

assign new_data = last_POST & in_IDLE;

always@ (posedge clk )begin
    last_POST <= in_POST;
end

always @(posedge clk )begin
    stopper <= (in_IDLE) ? 1'b1 : ((transaction_counter == 4'd8)? 1'b0: stopper);
end

always@ (posedge clk) begin
    if (reset) begin
        state <= IDLE;
    end else case(state)
        IDLE : state <= (read) ? PRE : state;
        PRE  : state <= (ESclk) ? WORKING : state;
        WORKING: state <= (~|{transaction_counter, stopper}) ? POST : state;
        POST   : state <= IDLE;
    endcase
end

always@ (posedge SCLK or posedge reset) begin
     if (reset) begin
        rx_buff <= 12'd0;
     end else begin
        rx_buff <= {rx_buff[11:0], MISO};
     end
end

always @ (posedge clk) begin
    audio <= (in_POST) ? rx_buff[12:1] : audio;
end

assign CS = in_IDLE;

assign SCLK = (in_WORKING) ? ESclk: 1'b1;
endmodule



module Top(
    input clk,
    input reset,
    input MISO,// master in slave out
    output SCLK,CS, // serial clock and chip select
    output [11:0] raw_audio_out,
    output new_data_ready
    );
    
    wire spi_clk;
    reg [2:0] clk_div_ctr = 3'b0;
    
    // Generate SPI clock @ 12.5 MHz
    always @(posedge clk) begin
        if (reset) begin
            clk_div_ctr <= 3'b0;
        end else begin
            clk_div_ctr <= clk_div_ctr + 1;
        end
    end
    
    assign spi_clk = clk_div_ctr[2];
    
    mic3 mic3_inst (
        .clk (clk),
        .reset (reset),
        .ESclk (spi_clk),
        .MISO  (MISO),
        .SCLK  (SCLK),
        .CS    (CS),
        .read (1'b1),
        .audio (raw_audio_out),
        .new_data(new_data_ready)
    );
endmodule
