`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: audio_equalizer_top
// Description: Top-level integration module for audio equalizer system
//              INTEGER VERSION (no Q1.15 format)
//              Audio range: -2048 to 2047 (12-bit signed)
//              Gain range: 0 to 15 (4-bit, where 8 = unity gain)
//////////////////////////////////////////////////////////////////////////////////

module audio_equalizer_top (
    input  wire clk,           // 100 MHz FPGA clock
    input  wire rst,           // Active-high reset button (btnC)
    input  wire [15:0]sw,
    // Pmod MIC3 interface (SPI) - Pmod JA
              // SCLK to MIC3
    
    // Pmod DA2 interface (SPI) - Pmod JC (SINGLE CHANNEL)
             // SCLK to DA2
    input [11:0]mic_audio,
    input mic_new_data,
    output [11:0]dac_value
    
);

    //==========================================================
    // Internal signals
    //==========================================================
    wire rst_n;                    // Active-low reset for equalizer
    //wire [11:0] mic_audio;         // 12-bit audio from microphone
    //wire mic_new_data;             // New sample available flag
    wire signed [15:0] audio_in;   // 16-bit signed input to equalizer
    wire signed [15:0] eq_out;     // 16-bit signed output from equalizer
    
    // SPI clock generation signals
    wire ext_spi_clk;              // External SPI clock (25 MHz)
    
    // Equalizer gain controls (4-bit values, 8 = unity gain)
    wire [3:0] gain_low;
    wire [3:0] gain_mid;
    wire [3:0] gain_high;

    wire signed [15:0] final_audio_output;
    //wire [11:0] dac_value;         // 12-bit unsigned output to DAC
    
    // Debug register to hold mic audio
    reg [11:0] mic_audio_reg;
    
    //==========================================================
    // Reset polarity conversion
    //==========================================================
    assign rst_n = ~rst;
    
    //==========================================================
    // Gain control - Simple integer values (0-15)
    // 0  = mute (0x)
    // 4  = 0.5x (cut)
    // 8  = 1.0x (unity)
    // 12 = 1.5x (boost)
    // 15 = ~2.0x (max boost, may clip)
    //==========================================================
    assign gain_low = (sw[1:0] == 2'b00) ? 4'd8 :  // Unity
                      
                      (sw[1:0] == 2'b10) ? 4'd15 : // Boost (1.5x)
                                           4'd0;   // Mute
    
    assign gain_mid = (sw[3:2] == 2'b00) ? 4'd8 :  // Unity
                      
                      (sw[3:2] == 2'b10) ? 4'd15 : // Boost (1.5x)
                                           4'd0;   // Mute
    
    assign gain_high = (sw[5:4] == 2'b00) ? 4'd8 :  // Unity
                       
                       (sw[5:4] == 2'b10) ? 4'd15 : // Boost (1.5x)
                                            4'd0;   // Mute


  
    
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mic_audio_reg <= 12'd2048;  // Center value
        end else if (mic_new_data) begin
            mic_audio_reg <= mic_audio;
        end
    end
    
    
    wire signed [12:0] mic_signed_13bit;
    assign mic_signed_13bit = {1'b0, mic_audio_reg} - 13'sd2048;
    assign audio_in = {{3{mic_signed_13bit[12]}}, mic_signed_13bit}; // Sign extend
 
   
    equaliser #(
        .DATA_WIDTH(16)
    ) u_equaliser (
        .clk(clk),
        .rst_n(rst_n),
        .sample_in(audio_in),
        .gain_low(gain_low),
        .gain_mid(gain_mid),
        .gain_high(gain_high),
        .sample_out(eq_out)
    );
    
    
    assign final_audio_output = eq_out;

 
    wire [11:0] dac_direct_bypass;
    wire [11:0] dac_converted;
    
    // Direct bypass - just pass microphone data through
    assign dac_direct_bypass = mic_audio_reg;
    
    // Normal conversion path
    wire signed [15:0] clamped_audio;
    assign clamped_audio = (final_audio_output > 16'sd2047) ? 16'sd2047 :
                          (final_audio_output < -16'sd2048) ? -16'sd2048 :
                          final_audio_output;
    
    wire signed [16:0] dac_offset;
    assign dac_offset = clamped_audio + 17'sd2048; // Add offset for unsigned
    assign dac_converted = dac_offset[11:0];
    
   
    assign dac_value = dac_converted;

    
    wire update_dac;
    wire sync_dac;
    wire sclk_dac;
    wire sclkdac_en;
    

endmodule