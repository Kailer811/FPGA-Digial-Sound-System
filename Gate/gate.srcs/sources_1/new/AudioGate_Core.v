
module AudioGate_Core(
    input clk,
    input reset,
    input [11:0] mic_in, // CHANGED: Input is now unsigned
    input [11:0] envelope_in, open_threshold, close_threshold,
    output reg [11:0] audio_output, // CHANGED: Output is now unsigned
    output isOpen
    );
    // define the states for the gate
    parameter GATE_CLOSED = 1'b0;
    parameter GATE_OPEN   = 1'b1;
    parameter SILENCE     = 12'd2048; 
    
    reg GATE_STATE        = GATE_CLOSED;
    assign isOpen = GATE_STATE == GATE_OPEN;
    
    //===================================
    // state machine for the gate control
    //===================================
    always @(posedge clk) begin
        if (reset) begin
            GATE_STATE <= GATE_CLOSED;
        end else begin
            case (GATE_STATE)
                GATE_CLOSED: begin
                    if (envelope_in >= open_threshold) begin
                        GATE_STATE <= GATE_OPEN;
                    end
                end
                GATE_OPEN: begin
                    if (envelope_in < close_threshold) begin
                        GATE_STATE <= GATE_CLOSED;
                    end
                end
                default: GATE_STATE <= GATE_CLOSED;
            endcase
        end
    end
    
    // Implementing the muting logic:
    always @(*) begin
        if (GATE_STATE == GATE_OPEN) 
        begin
            // if the gate is open, then pass the audio through
            audio_output = mic_in;
        end
        else 
        begin
            // if the gate is closed, output silence (the ADC midpoint)
            audio_output = SILENCE; 
        end
    end
endmodule