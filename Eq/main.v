`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: audio_equalizer_top
// Description: Top-level integration module for audio equalizer system
//              Connects Pmod MIC3 (JA) -> Equalizer (3-band FIR) -> Pmod DA2 (JC) via amp2
//              SINGLE CHANNEL VERSION
//////////////////////////////////////////////////////////////////////////////////

module audio_equalizer_top (
    input  wire clk,           // 100 MHz FPGA clock
    input  wire rst,           // Active-high reset button (btnC)
    input  wire [15:0]sw,
    // Pmod MIC3 interface (SPI) - Pmod JA
    output wire JA1,           // CS to MIC3
    input  wire JA3,           // MISO from MIC3
    output wire JA4,           // SCLK to MIC3
    
    // Pmod DA2 interface (SPI) - Pmod JC (SINGLE CHANNEL)
    output wire JC1,           // SYNC to DA2
    output wire JC2,           // SDATA to DA2 channel 0
    output wire JC4,           // SCLK to DA2
    
    // Optional: Status LEDs for debugging
    output wire [15:0] led     // LED indicators
);

    //==========================================================
    // Internal signals
    //==========================================================
    wire rst_n;                    // Active-low reset for equalizer
    wire [11:0] mic_audio;         // 12-bit audio from microphone
    wire mic_new_data;             // New sample available flag
    wire [11:0] mic_audio_attenuated;
    wire signed [15:0] audio_in;   // 16-bit signed input to equalizer (Q1.15)
    wire signed [15:0] mic_signed;
    wire signed [15:0] eq_out;     // 16-bit signed output from equalizer (Q1.15)
    
    // SPI clock generation signals
    wire ext_spi_clk;              // External SPI clock (25 MHz)
    wire dac_working;              // DAC working status
    
    // Equalizer gain controls (NOW 16-bit Q1.15 values)
    wire [15:0] gain_low;
    wire [15:0] gain_mid;
    wire [15:0] gain_high;

    wire signed [15:0] final_audio_output;
    wire [11:0] dac_value;         // 12-bit unsigned output to DAC
    
    //==========================================================
    // Reset polarity conversion
    //==========================================================
    assign rst_n = ~rst;
    
    //==========================================================
    // Gain control - Now Q1.15 values for gain
    // 16'sh7FFF (32767) = 1.0x gain
    // 16'sh3FFF (16383) = 0.5x gain
    // 16'sh0000 (0)     = 0x gain (mute)
    // 16'hFFFF          = -1.0x gain (inverts audio)
    // We'll use approx 0.5x, 1.0x, 2.0x (clipping may occur at 2.0x)
    //==========================================================
    assign gain_low = (sw[1:0] == 2'b01) ? 16'sh3FFF :  // 0.5x (Cut)
                      (sw[1:0] == 2'b10) ? 16'shFFFF : // -1.0x (Invert for demo of higher value, or use 16'sh7FFF + 16'sh3FFF for boost up to max)
                                           16'sh7FFF;  // 1.0x (Unity)
    assign gain_mid = (sw[4:3] == 2'b01) ? 16'sh3FFF :  // 0.5x (Cut)
                      (sw[4:3] == 2'b10) ? 16'shFFFF : // -1.0x
                                           16'sh7FFF;  // 1.0x (Unity)
    assign gain_high = (sw[7:6] == 2'b01) ? 16'sh3FFF : // 0.5x (Cut)
                       (sw[7:6] == 2'b10) ? 16'shFFFF : // -1.0x
                                            16'sh7FFF; // 1.0x (Unity)

    //==========================================================
    // LED status indicators (optional - for debugging)
    //==========================================================
    assign led[11:0] = mic_audio_attenuated;
    assign led[12] = mic_new_data;
    assign led[13] = dac_working;
    assign led[14] = mic_new_data;  // Pulse indicator
    assign led[15] = ~rst;
    
    //==========================================================
    // Clock divider for SPI (100 MHz -> 25 MHz)
    //==========================================================
    clkDiv25en u_clk_div (
        .clk(clk),
        .rst(rst),
        .en(1'b1),              // Always enabled
        .SCLK(ext_spi_clk)
    );
    
    //==========================================================
    // Pmod MIC3 interface - JA connector
    // JA1 = CS, JA3 = MISO, JA4 = SCLK
    //==========================================================
    mic3 u_mic3 (
        .clk(clk),
        .rst(rst),
        .ext_spi_clk(ext_spi_clk),
        // SPI signals
        .SCLK(JA4),
        .CS(JA1),
        .MISO(JA3),
        // Data interface
        .read(1'b1),            // Continuous reading mode
        .audio(mic_audio),
        .new_data(mic_new_data)
    );
    
    //==========================================================
    // Convert 12-bit unsigned microphone data to 16-bit signed (Q1.15)
    // MIC3 outputs unsigned 12-bit, equalizer expects signed 16-bit
    //==========================================================
    assign mic_audio_attenuated = mic_audio;
    // Conversion to Q1.15: shift 12-bit range [-2048, 2047] to 16-bit range [-32768, 32767]
    // Max value 2047 -> 2047 * 16 = 32752 (close to 32767)
    // Min value -2048 -> -2048 * 16 = -32768
    assign mic_signed = {4'b0, mic_audio} - 16'sd2048; // 12-bit signed range [-2048, 2047]
    assign audio_in = mic_signed << 4; // Scale up to Q1.15 (16x multiplier)
 
    //==========================================================
    // 3-Band Parametric Equalizer
    // Contains low_band_fir, mid_band_fir, high_band_fir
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
    
    wire signed [15:0] eq_out_bypass;
    assign eq_out_bypass = (sw[15]) ? audio_in : eq_out;

    // Master Mute using sw[0]
    assign final_audio_output = (sw[0]) ? 16'sd0 : eq_out_bypass;

    //==========================================================
    // Convert 16-bit signed (Q1.15) equalizer output to 12-bit unsigned for DAC
    //==========================================================
    wire signed [15:0] dac_pre_clip_12bit_signed = final_audio_output >>> 4; // Divide by 16 to get to 12-bit signed range

    wire signed [16:0] dac_offset;
    assign dac_offset = dac_pre_clip_12bit_signed + 17'sd2048; // Add offset for unsigned conversion
    
    // Clip to 12-bit range
    assign dac_value = (dac_pre_clip_12bit_signed > 16'sd2047) ? 12'hFFF : // Positive clip if > 2047
                       (dac_pre_clip_12bit_signed < 16'sd2048) ? 12'd0 : // Negative clip if < -2048
                       dac_offset[11:0];                                  // Normal range

    //==========================================================
    // Use amp2 module to handle DAC output
    // amp2 handles da2AutoUpdate, da2, and clkDiv25en internally
    //==========================================================
    amp2 u_amp2 (
        .clk(clk),
        .rst(rst),
        .audio(dac_value),
        .sync_dac(JC1),
        .sclk_dac(JC4),
        .sdata_dac(JC2),
        .sdata_dac2()      // Optional duplicate output (not used)
    );

endmodule