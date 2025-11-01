`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: audio_equalizer_top
// Description: Top-level integration module for audio equalizer system
//              Connects Pmod MIC3 (JA) -> Equalizer (3-band FIR) -> Pmod DA2 (JC)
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
    wire signed [15:0] audio_in;   // 16-bit signed input to equalizer
    wire signed [15:0] mic_signed;
    wire signed [15:0] eq_out;     // 16-bit signed output from equalizer
    wire [11:0] dac_value;         // 12-bit unsigned output to DAC
    
    // SPI clock generation signals
    wire ext_spi_clk;              // External SPI clock (25 MHz)
    wire dac_update;               // DAC update trigger
    wire dac_working;              // DAC working status
    
    // Equalizer gain controls (fixed or from switches)
    wire [8:0] gain_low;
    wire [8:0] gain_mid;
    wire [8:0] gain_high;
    
    //==========================================================
    // Reset polarity conversion
    //==========================================================
    assign rst_n = ~rst;
    
    //==========================================================
    // Gain control - Fixed values for testing
    // Modify these values to adjust EQ: 255 = max, 128 = unity, 0 = mute
    //==========================================================
    assign gain_low = (sw[1:0] == 2'b01) ? 9'd128 :
                      (sw[1:0] == 2'b10) ? 9'd511 :
                                           9'd384;   // Bass (0-2kHz)
    assign gain_mid = (sw[4:3] == 2'b01) ? 9'd128 :
                      (sw[4:3] == 2'b10) ? 9'd511 :
                                           9'd384;   // Mid (2-8kHz)
    assign gain_high = (sw[7:6] == 2'b01) ? 9'd128 :
                       (sw[7:6] == 2'b10) ? 9'd511 :
                                            9'd384;  // Treble (8-24kHz)
    
    //==========================================================
    // LED status indicators (optional - for debugging)
    //==========================================================
    assign led[11:0] = mic_audio_attenuated;
    assign led[12] = mic_new_data;
    assign led[13] = dac_working;    // Should pulse when transmitting
    assign led[14] = dac_update;     // Should pulse on new data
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
    
    // Add after mic3 instantiation (around line 105):
//    reg [3:0] sample_divider;
//    reg dac_trigger;
    
//    always @(posedge clk) begin
//        if (rst) begin
//            sample_divider <= 4'd0;
//            dac_trigger <= 1'b0;
//        end else begin
//            if (mic_new_data) begin
//                sample_divider <= sample_divider + 1'b1;
//                // Only update DAC every 16 samples (reduce rate to ~3kHz)
//                dac_trigger <= (sample_divider == 4'd0);
//            end else begin
//                dac_trigger <= 1'b0;
//            end
//        end
//    end
    
//    assign dac_update = dac_trigger;
    //==========================================================
    // Convert 12-bit unsigned microphone data to 16-bit signed
    // MIC3 outputs unsigned 12-bit, equalizer expects signed 16-bit
    //==========================================================
    assign mic_audio_attenuated = mic_audio;
    assign mic_signed = {4'b0, mic_audio} - 16'sd2048;  // 12-bit unsigned to signed
    assign audio_in = mic_signed <<< 4;  // Scale up to 16-bit range
 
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
//    assign eq_out = audio_in;
    
    //==========================================================
    // Convert 16-bit signed equalizer output to 12-bit unsigned
    // Add offset to convert from signed to unsigned for DAC
    //==========================================================
    wire signed [16:0] dac_offset;
    assign dac_offset = eq_out + 17'sd32768;  // Add offset for unsigned conversion
    
    // Clip to 12-bit range and extract upper 12 bits
    assign dac_value = (dac_offset[16]) ? 12'd0 :              // Negative clip
                       (|dac_offset[15:12]) ? 12'hFFF :        // Positive clip
                       dac_offset[11:0];                       // Normal range
    
    //==========================================================
    // Auto-update module for DAC (single channel)
    // Generates update signal when DAC value changes
    //==========================================================
    da2AutoUpdate u_dac_auto_update (
        .clk(clk),
        .rst(rst),
        .SYNC(JC1),
        .update(dac_update),
        .chmode(2'b00),        // Channel enabled mode
        .value(dac_value)
    );
//    assign dac_update = mic_new_data;
    
    //==========================================================
    // DAC clock enable module
    //==========================================================
    da2ClkEn u_dac_clk_en (
        .clk(clk),
        .en(dac_working),
        .ext_spi_clk(ext_spi_clk),
        .SCLK(JC4)
    );
    
    //==========================================================
    // Pmod DA2 interface (single channel) - JC connector
    // JC1 = SYNC, JC2 = SDATA, JC4 = SCLK
    //==========================================================
    da2 u_da2 (
        .clk(clk),
        .rst(rst),
        // SPI signals
        .SCLK(JC4),
        .SDATA(JC2),
        .SYNC(JC1),
        // Control
        .working(dac_working),
        // Data
        .chmode(2'b00),        // Channel enabled
        .value(dac_value),
        .update(dac_update)
    );

endmodule