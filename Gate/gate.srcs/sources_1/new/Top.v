`timescale 1ns / 1ps

module Top(
    input clk,
    input reset, // btnC
    input MISO,  // master in slave out
    input [7:0] sw,
    output SCLK, CS, // serial clock and chip select
    output DAC_SCLK, // DAC Serial Clock
    output SDATA_DAC2, // DAC Data (Master Out, Slave In)
    output DAC_SYNC, // DAC Sync/Chip Select
    output SDATA_DAC, // DAC pin2
    output [15:0] led
    );
    //=====================
    // Params and Constants
    //=====================
    localparam DATA_WIDTH = 12;
    localparam FXP_WIDTH  = 24;
    localparam ADC_MIDPOINT = 12'd2048;
    
    // Very fast attack (instant response to loud signals)
    localparam [FXP_WIDTH-1:0] ALPHA_ATTACK_FXP = 24'h000800;
    
    //=====================
    // Internal wires
    //=====================
    wire [11:0] raw_audio_data;
    wire [11:0] audio_to_process; // This is now the raw audio signal
    wire [11:0] gated_audio;
    wire [11:0] processed_audio_out;
    wire [11:0] open_threshold_wire;
    wire [11:0] close_threshold_wire;
    wire [23:0] release_time_wire;
    wire [11:0] envelope_level;
    wire isOpen;
    wire enable_gate;
    wire [11:0] final_audio_out;
    reg [15:0] led_internal;
    wire new_sample;
    //=====================
    // Signal Routing
    //=====================
    // The DC Offset Removal block has been removed.
    // All processing is now done on the raw audio signal from the microphone.
    assign audio_to_process = raw_audio_data;
    
    //=====================
    // Control Logic
    //=====================
    assign enable_gate = sw[7];
    // Use the raw audio for the bypass path as well
    assign processed_audio_out = sw[5] ? gated_audio : audio_to_process;
    assign final_audio_out = enable_gate ? processed_audio_out : ADC_MIDPOINT;
    assign led = enable_gate ? led_internal : 16'b0;

    //====================
    // Envelope detector instance
    //====================
    envelope_detector env_inst(
        .clk       (clk),
        .reset     (reset),
        .mic_in    (audio_to_process),
        .ATTACK    (ALPHA_ATTACK_FXP),
        .RELEASE   (release_time_wire),
        .envelope_out (envelope_level)
    );
    
    //====================
    // Control logic instance
    //====================
    ControlLogic con_inst(
        .sw  (sw),
        .open_threshold  (open_threshold_wire),
        .close_threshold (close_threshold_wire),
        .release_time    (release_time_wire)
    );
    
    //===================
    // Audio gate core
    //===================
AudioGate_Core main_inst(
        .clk(clk),
        .reset(reset),
        .sample_tick(new_sample),    
        .mic_in(audio_to_process),
        .envelope_in(envelope_level),
        .open_threshold(open_threshold_wire),
        .close_threshold(close_threshold_wire),
        .audio_output(gated_audio),
        .isOpen(isOpen)
    );
    
    //===================
    // SPI clock generation
    //===================
    wire ext_spi_clk;
    reg [2:0] spi_div;
    always @(posedge clk) spi_div <= spi_div + 3'd1;
    assign ext_spi_clk = spi_div[2]; // 100 MHz / 8 = 12.5 MHz
  
    //===================
    // LED volume meter
    //===================
    wire [11:0] audio_abs;
    assign audio_abs = (audio_to_process >= ADC_MIDPOINT) ? 
                       (audio_to_process - ADC_MIDPOINT) : 
                       (ADC_MIDPOINT - audio_to_process);
    
    always @(*) begin
           led_internal[0]  = (audio_abs > 1000);
           led_internal[1]  = (audio_abs > 1067);
           led_internal[2]  = (audio_abs > 1134);
           led_internal[3]  = (audio_abs > 1201);
           led_internal[4]  = (audio_abs > 1268);
           led_internal[5]  = (audio_abs > 1335);
           led_internal[6]  = (audio_abs > 1402);
           led_internal[7]  = (audio_abs > 1469);
           led_internal[8]  = (audio_abs > 1536);
           led_internal[9]  = (audio_abs > 1603);
           led_internal[10] = (audio_abs > 1670);
           led_internal[11] = (audio_abs > 1737);
           led_internal[12] = (audio_abs > 1804);
           led_internal[13] = (audio_abs > 1871);
           led_internal[14] = (audio_abs > 1938);
           led_internal[15] = isOpen & sw[5];
       end

    //===================
    // Microphone Module
    //===================
    mic3 uut(
        .clk        (clk),
        .reset      (reset),
        .ESclk      (ext_spi_clk),
        .MISO       (MISO),
        .read       (enable_gate),
        .SCLK       (SCLK),
        .CS         (CS),
        .new_data   (new_sample),
        .audio      (raw_audio_data) 
    );

    //===================
    // DAC Module
    //===================
    amp2 amp(
        .clk(clk), 
        .reset(reset), 
        .audio(final_audio_out), 
        .sync_dac(DAC_SYNC), 
        .sclk_dac(DAC_SCLK), 
        .sdata_dac(SDATA_DAC), 
        .sdata_dac2(SDATA_DAC2)
    );
endmodule