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
    localparam ADC_MIDPOINT = 12'd2048; // Unsigned silence value
    
    localparam [FXP_WIDTH-1:0] ALPHA_ATTACK_FXP = 24'h00100; // fast attack
    
    //=====================
    // internal wires
    //=====================
    wire [11:0] raw_audio_data;
    wire [11:0] gated_audio;
    wire [11:0] processed_audio_out;
    wire [11:0] open_threshold_wire;
    wire [11:0] close_threshold_wire;
    wire [23:0] release_time_wire;
    wire [11:0] envelope_level;
    wire isOpen;
    wire new_data;
    wire read;
    wire enable_gate;
    wire [11:0] final_audio_out;
    reg [15:0] led_internal;
    
    //=====================
    // Control Logic
    //=====================
    assign enable_gate = sw[7];
    assign read = enable_gate;
    assign processed_audio_out = sw[5] ? gated_audio : raw_audio_data;
    assign final_audio_out = enable_gate ? processed_audio_out : ADC_MIDPOINT;
    assign led = enable_gate ? led_internal : 16'b0;

    //====================
    //envelope detector inst
    //====================
    envelope_detector env_inst(
        .clk       (clk),
        .reset     (reset),
        .mic_in (raw_audio_data), 
        .ATTACK (ALPHA_ATTACK_FXP),
        .RELEASE (release_time_wire),
        .envelope_out (envelope_level)
    );
    
    //====================
    //control logic inst
    //====================
    ControlLogic con_inst(
        .clk (clk),
        .sw  (sw),
        .open_threshold (open_threshold_wire),
        .close_threshold (close_threshold_wire),
        .release_time     (release_time_wire)
    );
    
    //===================
    //Audio gate core
    //===================
    AudioGate_Core main_inst(
        .clk (clk),
        .reset (reset),
        .mic_in (raw_audio_data), 
        .envelope_in (envelope_level),
        .open_threshold (open_threshold_wire),
        .close_threshold (close_threshold_wire),
        .audio_output (gated_audio),
        .isOpen (isOpen)
    );     
    
    wire ext_spi_clk;
    reg [2:0] spi_div;
    always @(posedge clk) spi_div <= spi_div + 3'd1;
    assign ext_spi_clk = spi_div[2]; // 100 MHz / 8 = 12.5 MHz
  
    // Logic to drive the internal LED register
    always @(*) begin
        // Level meter based on the raw input from the microphone
        led_internal[0]  = (raw_audio_data > 12'd241);
        led_internal[1]  = (raw_audio_data > 12'd482);
        led_internal[2]  = (raw_audio_data > 12'd723);
        led_internal[3]  = (raw_audio_data > 12'd964);
        led_internal[4]  = (raw_audio_data > 12'd1205);
        led_internal[5]  = (raw_audio_data > 12'd1446);
        led_internal[6]  = (raw_audio_data > 12'd1686);
        led_internal[7]  = (raw_audio_data > 12'd1927);
        led_internal[8]  = (raw_audio_data > 12'd2168);
        led_internal[9]  = (raw_audio_data > 12'd2409);
        led_internal[10] = (raw_audio_data > 12'd2650);
        led_internal[11] = (raw_audio_data > 12'd2891);
        led_internal[12] = (raw_audio_data > 12'd3132);
        led_internal[13] = (raw_audio_data > 12'd3373);
        led_internal[14] = (raw_audio_data > 12'd3614);
        led_internal[15] = isOpen & sw[5];
    end

    // Microphone Module Instance
    mic3 uut(
        .clk        (clk),
        .reset      (reset),
        .ESclk      (ext_spi_clk),
        .MISO       (MISO),
        .read       (read),
        .SCLK       (SCLK),
        .CS         (CS),
        .new_data   (new_data),
        .audio      (raw_audio_data) 
    );

    // DAC Module Instance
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