`timescale 1ns / 1ps

module ControlLogic(
    input clk,
    input [7:0] sw,
    output reg [11:0] open_threshold,
    output reg [11:0] close_threshold,
    output reg [23:0] release_time
    );
    // Integer Value = 2047 * 10^(dBFS / 20) this formula calculates the dB
    localparam HIGH   = 12'd600;  // -10.7 dBFS
    localparam MEDIUM = 12'd300;  // -16.7 dBFS
    localparam LOW    = 12'd150;  // -22.7 dBFS
    localparam MIN    = 12'd75;   // -28.7 dBFS
    // params for release
    localparam SLOW_REL = 24'hFFF9B0;
    localparam MED_REL  = 24'hFFF2F1;
    localparam FAST_REL = 24'hFFBC72;
    localparam ZERO_REL = 24'h0;
    
    // Mapping Switches to Parameters
    always @(*) begin
        case (sw[2:0])
            3'b000:  open_threshold = MIN;
            3'b001:  open_threshold = LOW;
            3'b010:  open_threshold = MEDIUM;
            3'b100:  open_threshold = HIGH;
            default: open_threshold = MEDIUM;
    endcase
        close_threshold = (open_threshold)/2; // gap between open and close levels
        case (sw[4:3])
            2'b00:   release_time = SLOW_REL;           
            2'b01:   release_time = MED_REL;           
            2'b10:   release_time = FAST_REL;           
            2'b11:   release_time = ZERO_REL;
            default: release_time = MED_REL;  
        endcase        
    end
endmodule
