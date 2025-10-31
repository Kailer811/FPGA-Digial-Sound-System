module AudioGate_Core(
    input clk,
    input reset,
    input sample_tick,              
    input [11:0] mic_in,
    input [11:0] envelope_in,
    input [11:0] open_threshold,
    input [11:0] close_threshold,
    output reg [11:0] audio_output,
    output isOpen
);
    //==========================
    // Parameters
    //==========================
    localparam GATE_CLOSED = 1'b0;
    localparam GATE_OPEN   = 1'b1;
    localparam [11:0] SILENCE = 12'd2048;   // midpoint (silence)
    
    // 0.5 seconds at ~48 kHz sample rate
    localparam integer CLOSE_COUNT_MAX = 17'd46875; 

    //==========================
    // Internal registers
    //==========================
    reg gate_state_q;
    reg [15:0] below_count;

    assign isOpen = (gate_state_q == GATE_OPEN);

    //==========================
    // Main process
    //==========================
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            gate_state_q <= GATE_CLOSED;
            below_count  <= 16'd0;
            audio_output <= SILENCE;
        end 
        else if (sample_tick) begin
            case (gate_state_q)
                //--------------------------------------------
                // Gate closed: open immediately if loud enough
                //--------------------------------------------
                GATE_CLOSED: begin
                    if (envelope_in >= open_threshold) begin
                        gate_state_q <= GATE_OPEN;
                        below_count  <= 0;
                    end
                end

                //--------------------------------------------
                // Gate open: close if quiet for long enough
                //--------------------------------------------
                GATE_OPEN: begin
                    if (envelope_in < close_threshold) begin
                        if (below_count >= CLOSE_COUNT_MAX) begin
                            gate_state_q <= GATE_CLOSED;
                            below_count  <= 0;
                        end else begin
                            below_count <= below_count + 1;
                        end
                    end else begin
                        below_count <= 0; 
                    end
                end
            endcase

            // Output selection
            audio_output <= (gate_state_q == GATE_OPEN) ? mic_in : SILENCE;
        end
    end
endmodule
