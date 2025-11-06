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
    // Optional: Status LEDs for debugging  // LED indicators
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
                      (sw[1:0] == 2'b01) ? 4'd4 :  // Cut (0.5x)
                      (sw[1:0] == 2'b10) ? 4'd12 : // Boost (1.5x)
                                           4'd0;   // Mute
    
    assign gain_mid = (sw[3:2] == 2'b00) ? 4'd8 :  // Unity
                      (sw[3:2] == 2'b01) ? 4'd4 :  // Cut (0.5x)
                      (sw[3:2] == 2'b10) ? 4'd12 : // Boost (1.5x)
                                           4'd0;   // Mute
    
    assign gain_high = (sw[5:4] == 2'b00) ? 4'd8 :  // Unity
                       (sw[5:4] == 2'b01) ? 4'd4 :  // Cut (0.5x)
                       (sw[5:4] == 2'b10) ? 4'd12 : // Boost (1.5x)
                                            4'd0;   // Mute

    //==========================================================
    // LED status indicators (optional - for debugging)
    //==========================================================
//    assign led[11:0] = mic_audio;
//    assign led[12] = mic_new_data;
//    assign led[13] = 1'b1;  // Always on to show system is running
//    assign led[14] = mic_new_data;
//    assign led[15] = ~rst;
    
    //==========================================================
    // Clock divider for SPI (100 MHz -> 25 MHz)
    //==========================================================
//    clkDiv25en u_clk_div (
//        .clk(clk),
//        .rst(rst),
//        .en(1'b1),              // Always enabled
//        .SCLK(ext_spi_clk)
//    );
    
    //==========================================================
    // Pmod MIC3 interface - JA connector
    // Continuously read from microphone
    //==========================================================
//    mic3 u_mic3 (
//        .clk(clk),
//        .rst(rst),
//        .ext_spi_clk(ext_spi_clk),
//        // SPI signals
//        .SCLK(JA4),
//        .CS(JA1),
//        .MISO(JA3),
//        // Data interface
//        .read(1'b1),            // Continuous reading mode
//        .audio(mic_audio),
//        .new_data(mic_new_data)
//    );
    
    //==========================================================
    // Capture microphone data
    //==========================================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mic_audio_reg <= 12'd2048;  // Center value
        end else if (mic_new_data) begin
            mic_audio_reg <= mic_audio;
        end
    end
    
    //==========================================================
    // Convert 12-bit unsigned microphone data to 16-bit signed
    // MIC3 outputs unsigned 12-bit (0-4095)
    // Convert to signed: subtract 2048 to get range -2048 to 2047
    // Then sign-extend to 16 bits
    //==========================================================
    wire signed [12:0] mic_signed_13bit;
    assign mic_signed_13bit = {1'b0, mic_audio_reg} - 13'sd2048;
    assign audio_in = {{3{mic_signed_13bit[12]}}, mic_signed_13bit}; // Sign extend
 
    //==========================================================
    // 3-Band Parametric Equalizer (Integer version)
    //==========================================================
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
    
    // Bypass switch - when sw[15]=1, directly use mic data (no conversion)
    //wire signed [15:0] eq_out_bypass;
    //assign eq_out_bypass = (sw[15]) ? audio_in : eq_out;
    assign final_audio_output = eq_out;

    // Master Mute using sw[0]
    //assign final_audio_output = (sw[0]) ? 16'sd0 : eq_out_bypass;
    

    //==========================================================
    // Convert 16-bit signed back to 12-bit unsigned for DAC
    // Two paths:
    // 1. Direct bypass (sw[14]=1): Pass mic_audio directly to DAC
    // 2. Normal path: Convert signed audio back to unsigned
    //==========================================================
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
    
    // Select output based on sw[14] (direct hardware bypass for testing)
    //assign dac_value = (sw[14]) ? dac_direct_bypass : dac_converted;
    assign dac_value = dac_converted;

    //==========================================================
    // DAC output using corrected amp2 module
    // The amp2 module has a bug - it passes mic_new_data to da2's update port
    // Instead, we need to instantiate da2 and da2AutoUpdate correctly
    //==========================================================
    wire update_dac;
    wire sync_dac;
    wire sclk_dac;
    wire sclkdac_en;
    
     //Auto-generate update signal when audio value changes
//    da2AutoUpdate dacUpdater(
//        .clk(clk),
//        .rst(rst),
//        .SYNC(sync_dac),
//        .update(update_dac),
//        .chmode(2'd0),
//        .value(dac_value)
 //   );
    
    // DAC module - send audio data via SPI
    
    
   
    
 

endmodule