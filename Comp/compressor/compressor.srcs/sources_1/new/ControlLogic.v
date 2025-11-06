`timescale 1ns / 1ps

module ControlLogic(
    input [14:0] sw,
    output reg [11:0] open_threshold,
    output reg [11:0] close_threshold,
    output reg [23:0] release_time
    );
    
    
    localparam VERY_HIGH = 12'd1950;  // ~-2.7 dBFS (very loud sounds only)
    localparam HIGH      = 12'd1900;   // ~-10.7 dBFS (loud sounds)
    localparam MEDIUM    = 12'd1850;   // ~-20.2 dBFS (moderate sounds)
    localparam LOW       = 12'd1700;   // ~-26.2 dBFS (quiet sounds)
    localparam VERY_LOW  = 12'd1625;    // ~-32.2 dBFS (very quiet sounds)
    localparam MIN       = 12'd1600;    // ~-40.2 dBFS (cuts room noise)
    
    // Release time parameters
    // Alpha values for exponential decay
    // Higher alpha = faster release (envelope decays quicker)
    // Lower alpha = slower release (envelope decays slower)
    
    localparam SLOW_REL = 24'h000FFE; // ~50ms release (very slow)
    localparam MED_REL  = 24'h000FFA; // ~25ms release (moderate)
    localparam FAST_REL = 24'h000F80; // ~10ms release (fast)
    localparam INST_REL = 24'h000400; // ~0.5ms release (near instant)
    
    always @(*) begin
        case (sw[10:8])
            3'b000:  open_threshold = MIN;       
            3'b001:  open_threshold = VERY_LOW;  
            3'b010:  open_threshold = LOW;       
            3'b011:  open_threshold = MEDIUM;    
            3'b100:  open_threshold = HIGH;      
            3'b101:  open_threshold = VERY_HIGH; 
            default: open_threshold = LOW;       
        endcase
        
        // Hysteresis
        close_threshold = open_threshold*95/100; // 95% of open_threshold
        
        // SW[4:3] controls release time
        case (sw[12:11])
            2'b00:   release_time = SLOW_REL;            
            2'b01:   release_time = MED_REL;            
            2'b10:   release_time = FAST_REL;            
            2'b11:   release_time = INST_REL;  
            default: release_time = MED_REL;   
        endcase        
    end
endmodule