`timescale 1ns / 1ps

module Top(
    input clk,
    input reset, // btnC
    input MISO,// master in slave out
    input [7:0] sw,
    output SCLK,CS, // serial clock and chip select
    output DAC_SCLK, // DAC Serial Clock
    output DAC_MOSI, // DAC Data (Master Out, Slave In)
    output DAC_SYNC,  // DAC Sync/Chip Select
    output [0:0] led
    );
    //=====================
    // Params and Constants
    //=====================
    localparam DATA_WIDTH = 12;
    localparam FXP_WIDTH  = 24;
    localparam ADC_MIDPOINT = 12'd2048; // unsigned to signed conversion
    
    localparam [FXP_WIDTH-1:0] ALPHA_ATTACK_FXP = 24'h00100; // fast attack
    //=====================
    // internal wires
    //=====================
    wire new_data_ready;
    wire spi_clk;
    wire [11:0] raw_audio_data;
    wire signed [DATA_WIDTH-1:0] signed_mic_in; // crucial converted signal
    wire signed [11:0] processed_audio_out;
    wire [11:0] open_threshold_wire;
    wire [11:0] close_threshold_wire;
    wire [23:0] release_time_wire;
    wire [11:0] envelope_level;
    wire dac_spi_clk;
    wire dac_update_signal;
    wire dac_is_working;
    wire [11:0] unsigned_dac_value;
    wire isOpen;
    //=====================  
    // Generate SPI clock @ 12.5 MHz
    //=====================
    reg [2:0] clk_div_ctr = 3'b0;
    always @(posedge clk) begin
        if (reset) begin
            clk_div_ctr <= 3'b0;
        end else begin
            clk_div_ctr <= clk_div_ctr + 1;
        end
    end
    assign spi_clk = clk_div_ctr[2]; // clk/8
    //====================
    //convert unsigned to signed audio
    //====================
    assign signed_mic_in = raw_audio_data - ADC_MIDPOINT;
    assign DAC_SCLK = dac_spi_clk;
 //   assign raw_audio_out = raw_audio_data;
    //====================
    //mic3 PMOD inst
    //====================
    mic3 mic3_inst (
        .clk (clk),
        .reset (reset),
        .ESclk (spi_clk),
        .MISO  (MISO),
        .SCLK  (SCLK),
        .CS    (CS),
        .read (1'b1),
        .audio (raw_audio_data),
        .new_data(new_data_ready)
    );
    
    //====================
    //envelope detector inst
    //====================
    envelope_detector env_inst(
        .clk       (clk),
        .reset     (reset),
        .signed_mic_in (signed_mic_in),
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
        .signed_mic_in (signed_mic_in),
        .envelope_in (envelope_level),
        .open_threshold (open_threshold_wire),
        .close_threshold (close_threshold_wire),
        .audio_output (processed_audio_out),
        .isOpen (isOpen)
    );     
    assign unsigned_dac_value = processed_audio_out + 12'd2048;

    clkDiv25en dac_clk_gen_inst (
        .clk  (clk),            // Your 100MHz system clock
        .rst  (reset),
        .en   (dac_is_working), // Only generate a clock when the DAC is busy
        .SCLK (dac_spi_clk)     // The resulting 25MHz clock
    );
    
    da2AutoUpdate dac_updater_inst (
        .clk    (clk),
        .rst    (reset),
        .SYNC   (DAC_SYNC),           // Feedback from the main driver
        .update (dac_update_signal),  // Output to the main driver
        .chmode (2'b00),              // Channel enabled
        .value  (unsigned_dac_value)  // The audio data to check
    );
    
    da2 dac_driver_inst (
        .clk     (clk),
        .rst     (reset),
        .SCLK    (dac_spi_clk),        // The 25MHz clock from the generator
        .SDATA   (DAC_MOSI),           // The serial data output pin
        .SYNC    (DAC_SYNC),           // The chip select output pin
        .working (dac_is_working),     // Lets the clock generator know when it's busy
        .chmode  (2'b00),              // Channel enabled
        .value   (unsigned_dac_value), // The audio data to send
        .update  (dac_update_signal)   // The trigger from the auto-updater
    );
    assign led[0] = isOpen;
endmodule
