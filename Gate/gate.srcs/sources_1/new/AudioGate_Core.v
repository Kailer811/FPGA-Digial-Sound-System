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
    localparam GATE_CLOSED    = 2'b00;
    localparam GATE_OPEN      = 2'b01;
    localparam GATE_RELEASING = 2'b10;
    
    localparam [11:0] SILENCE = 12'd2048;
    localparam integer CLOSE_COUNT_MAX = 20'd781250; 

    //==========================
    // Internal registers
    //==========================
    reg [1:0] gate_state_q;
    reg [19:0] release_counter;

    assign isOpen = (gate_state_q == GATE_OPEN) || (gate_state_q == GATE_RELEASING);

    //==========================
    // Main process
    //==========================
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            gate_state_q <= GATE_CLOSED;
            release_counter <= 0;
        end 
        else if (sample_tick) begin
            case (gate_state_q)
                GATE_CLOSED: begin
                    if (envelope_in >= open_threshold) begin
                        gate_state_q <= GATE_OPEN;
                    end
                end

                GATE_OPEN: begin
                     if (envelope_in < close_threshold) begin
                         gate_state_q <= GATE_RELEASING;
                         release_counter <= 0; 
                     end
                end

                GATE_RELEASING: begin
                    if (envelope_in >= open_threshold) begin
                        gate_state_q <= GATE_OPEN;
                    end else if (release_counter >= CLOSE_COUNT_MAX) begin
                        gate_state_q <= GATE_CLOSED;
                    end else begin
                        release_counter <= release_counter + 1; 
                    end
                end

                default: begin
                    gate_state_q <= GATE_CLOSED;
                end
            endcase
        end
    end
    
    //==========================
    // Audio Output Logic
    //==========================
    always @(posedge clk) begin
        if (reset) begin
            audio_output <= SILENCE;
        end else begin
            if ((gate_state_q == GATE_OPEN) || (gate_state_q == GATE_RELEASING)) begin
                audio_output <= mic_in;
            end else begin
                audio_output <= SILENCE;
            end
        end
    end
endmodule