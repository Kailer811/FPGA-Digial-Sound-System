//module AudioGate_Core(
//    input clk,
//    input reset,
//    input [11:0] mic_in, 
//    input [11:0] envelope_in, open_threshold, close_threshold,
//    output reg [11:0] audio_output, // CHANGED: Output is now unsigned
//    output isOpen
//    );
//    // define the states for the gate
//    parameter GATE_CLOSED = 1'b0;
//    parameter GATE_OPEN   = 1'b1;
//    parameter SILENCE     = 12'd2048; 
    
//    reg GATE_STATE        = GATE_CLOSED;
//    assign isOpen = GATE_STATE == GATE_OPEN;
    
//    //===================================
//    // state machine for the gate control
//    //===================================
//    always @(posedge clk) begin
//        if (reset) begin
//            GATE_STATE <= GATE_CLOSED;
//            audio_output <= SILENCE;
//        end else begin
//            case (GATE_STATE)
//                GATE_CLOSED: begin
//                    if (envelope_in >= open_threshold) begin
//                        GATE_STATE <= GATE_OPEN;
//                    end
//                end
//                GATE_OPEN: begin
//                    if (envelope_in < close_threshold) begin
//                        GATE_STATE <= GATE_CLOSED;
//                    end
//                end
//                default: GATE_STATE <= GATE_CLOSED;
//            endcase

    
//    // Implementing the muting logic
//        if (GATE_STATE == GATE_OPEN) 
//        begin
//            // if the gate is open, then pass the audio through
//            audio_output <= mic_in;
//        end
//        else 
//        begin
//            // if the gate is closed, output silence (the ADC midpoint)
//            audio_output <= SILENCE; 
//        end
//    end
//    end
//endmodule

module AudioGate_Core(
    input clk,
    input reset,
    input [11:0] mic_in,
    input [11:0] envelope_in, open_threshold, close_threshold,
    output reg [11:0] audio_output,
    output isOpen
    );
    
    // define the states for the gate
    parameter GATE_CLOSED = 1'b0;
    parameter GATE_OPEN   = 1'b1;
    parameter SILENCE     = 12'd2048;

    // This value is chosen for a 48kHz sample rate to be ~2ms.
    // 48000 samples/sec -> 1 sample every ~20us. 100 samples * 20us = 2ms.
    // Increase this value if you still hear fluttering.
    parameter COUNT_THRESH = 8'd100;
    
    reg GATE_STATE        = GATE_CLOSED;
    reg [7:0] stable_count  = 0; // Counter for hysteresis

    assign isOpen = GATE_STATE == GATE_OPEN;
    
    always @(posedge clk) begin
        if (reset) begin
            GATE_STATE <= GATE_CLOSED;
            audio_output <= SILENCE;
            stable_count <= 0;
        end else begin
            

            case (GATE_STATE)
                GATE_CLOSED: begin
                    if (envelope_in >= open_threshold) begin
                        // Condition to open is met, start counting up.
                        if (stable_count == COUNT_THRESH) begin
                            GATE_STATE <= GATE_OPEN; // Open only after counter is full
                        end else begin
                            stable_count <= stable_count + 1;
                        end
                    end else begin
                        // Condition is not met, reset the counter.
                        stable_count <= 0;
                    end
                end
                
                GATE_OPEN: begin
                    if (envelope_in < close_threshold) begin
                        // Condition to close is met, start counting up.
                        if (stable_count == COUNT_THRESH) begin
                            GATE_STATE <= GATE_CLOSED; // Close only after counter is full
                        end else begin
                            stable_count <= stable_count + 1;
                        end
                    end else begin
                        stable_count <= 0;
                    end
                end
                default: GATE_STATE <= GATE_CLOSED;
            endcase

            
            if (GATE_STATE == GATE_OPEN) begin
                audio_output <= mic_in;
            end else begin
                audio_output <= SILENCE; 
            end
        end
    end
endmodule