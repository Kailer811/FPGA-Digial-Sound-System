module envelope_detector(
    input clk, 
    reset, 
    input [11:0] mic_in, 
    input [23:0] ATTACK, 
    input [23:0] RELEASE, 
    output [11:0] envelope_out 
);
    localparam DATA_WIDTH    = 12;
    localparam FXP_WIDTH     = 24;
    localparam FXP_FRAC_BITS = 12;
    localparam ADC_MIDPOINT  = 12'd2048;
    
    // register to store register value
    reg [FXP_WIDTH-1:0] envelope_q = 0;
    
    //=======================================
    // logic implementation
    //=======================================
    
    // rectify the input signal (take its absolute value relative to the midpoint)
    wire [DATA_WIDTH-1:0] abs_input;
    assign abs_input = (mic_in >= ADC_MIDPOINT) ? (mic_in - ADC_MIDPOINT) : (ADC_MIDPOINT - mic_in);
    
    // Pipeline registers to hold intermediate values
    reg [FXP_WIDTH-1:0]  alpha_selected_p1;
    reg [FXP_WIDTH-1:0]  input_fxp_p1;
    reg [FXP_WIDTH-1:0]  envelope_q_p1;
    
    reg [FXP_WIDTH*2-1:0] term1_p2, term2_p2; 
    
    always @(posedge clk) begin
        if (reset) begin
            envelope_q <= 0;

        end else begin

            input_fxp_p1 <= {abs_input, {FXP_FRAC_BITS{1'b0}}};
            envelope_q_p1 <= envelope_q; // Pass current envelope value to the next stage
            
            // select the correct alpha
            if ({abs_input, {FXP_FRAC_BITS{1'b0}}} > envelope_q) begin
                alpha_selected_p1 <= ATTACK;
            end else begin
                alpha_selected_p1 <= RELEASE;
            end
            
            term1_p2 <= ({1'b1, {(FXP_WIDTH-1){1'b0}}} - alpha_selected_p1) * input_fxp_p1;
            term2_p2 <= alpha_selected_p1 * envelope_q_p1;
            
            envelope_q <= {term1_p2 + term2_p2} >> FXP_FRAC_BITS;
        end
    end
    
    assign envelope_out = envelope_q[FXP_WIDTH-1:FXP_FRAC_BITS];
endmodule