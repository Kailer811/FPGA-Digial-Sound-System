`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/17/2025 09:44:42 AM
// Design Name: 
// Module Name: Test
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module Test(
    input clk,            // 100 MHz clock
    input reset,
    input miso,           // Data from MIC3
    output reg cs = 1,        // Chip Select
    output reg sclk = 0,      // SPI Clock
    output reg [15:0] led // LED output
);
    reg [15:0] clk_div = 0;
    reg [15:0] shift_reg = 0;
    reg [4:0]  bit_count = 0;
    reg [11:0] mic_val = 0;
    reg [11:0] mic_avg = 0;

    //--------------------------------------------------
    // Generate SPI clock (~1 MHz from 100 MHz)
    //--------------------------------------------------
    always @(posedge clk) begin
        clk_div <= clk_div + 1;
        if (clk_div == 50) begin       // divide by 100
            sclk <= ~sclk;
            clk_div <= 0;
        end
    end

    //--------------------------------------------------
    // SPI sampling: 16 bits per frame
    //--------------------------------------------------
    always @(posedge sclk or posedge reset) begin
        if (reset) begin
            cs <= 1;
            bit_count <= 0;
        end else begin
            if (bit_count == 0) cs <= 0;      // start frame
            if (bit_count < 16) begin
                shift_reg <= {shift_reg[14:0], miso};
                bit_count <= bit_count + 1;
            end else begin
                cs <= 1;                      // end frame
                mic_val <= shift_reg[15:4];   // keep 12 bits
                bit_count <= 0;
            end
        end
    end

    //--------------------------------------------------
    // Compute simple moving average (to stabilize LEDs)
    //--------------------------------------------------
    // DC removal and rectified magnitude
    wire signed [12:0] mic_signed = {1'b0, mic_val} - 13'd2048;
    wire [12:0] mic_abs = mic_signed[12] ? (~mic_signed + 13'd1) : mic_signed;
    
    // smooth the magnitude (instead of raw mic_val)
    always @(posedge clk or posedge reset) begin
      if (reset) mic_avg <= 0;
      else       mic_avg <= (mic_avg + mic_abs[11:0]) >> 1;
    end

    //--------------------------------------------------
    // Map mic_avg (0-4095) to 16 LEDs
    //--------------------------------------------------
    always @(posedge clk) begin
        case (mic_avg[11:8])   // use upper 4 bits
            4'h0: led = 16'b0000_0000_0000_0001;
            4'h1: led = 16'b0000_0000_0000_0011;
            4'h2: led = 16'b0000_0000_0000_0111;
            4'h3: led = 16'b0000_0000_0000_1111;
            4'h4: led = 16'b0000_0000_0001_1111;
            4'h5: led = 16'b0000_0000_0011_1111;
            4'h6: led = 16'b0000_0000_0111_1111;
            4'h7: led = 16'b0000_0000_1111_1111;
            4'h8: led = 16'b0000_0001_1111_1111;
            4'h9: led = 16'b0000_0011_1111_1111;
            4'hA: led = 16'b0000_0111_1111_1111;
            4'hB: led = 16'b0000_1111_1111_1111;
            4'hC: led = 16'b0001_1111_1111_1111;
            4'hD: led = 16'b0011_1111_1111_1111;
            4'hE: led = 16'b0111_1111_1111_1111;
            default: led = 16'b1111_1111_1111_1111;
        endcase
    end
endmodule
