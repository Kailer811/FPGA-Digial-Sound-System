`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/02/2025 03:03:00 PM
// Design Name: 
// Module Name: gate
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


module gate(
    input clk,
    input reset,
    input wire new_sample,
    input [14:0] sw,
    input wire [11:0] raw_audio_data,
    output wire [11:0] final_audio_data
     // DAC pin2

    );
        
        localparam DATA_WIDTH = 12;
        localparam FXP_WIDTH  = 24;
        localparam ADC_MIDPOINT = 12'd2048;
        
        // Very fast attack (instant response to loud signals)
        localparam [FXP_WIDTH-1:0] ALPHA_ATTACK_FXP = 24'h000800;
        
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
        

        //=====================
        // Signal Routing
        //=====================
        // The DC Offset Removal block has been removed.
        // All processing is now done on the raw audio signal from the microphone.
        assign audio_to_process = raw_audio_data;
        
        //=====================
        // Control Logic
        //=====================
        assign enable_gate = 1'b1;
        // Use the raw audio for the bypass path as well
       
        assign processed_audio_out = gated_audio;
        assign final_audio_data = processed_audio_out;

//        wire signed [12:0] mic_centered = {1'b0, audio_to_process} - 13'sd2048;          
//        wire signed [12:0] mic_abs      = mic_centered[12] ? (~mic_centered + 13'sd1):  mic_centered;              
//        wire [12:0] abs_x2              = {mic_abs, 1'b0};                               
//        wire [11:0] env_input           = abs_x2[12] ? 12'hFFF : abs_x2[11:0];           

    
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
            .sw  (sw[14:0]),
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
endmodule
