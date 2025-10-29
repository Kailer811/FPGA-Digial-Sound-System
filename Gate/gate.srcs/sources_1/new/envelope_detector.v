module envelope_detector(
    input clk, 
    input reset, 
    input [11:0] mic_in, 
    input [23:0] ATTACK, 
    input [23:0] RELEASE, 
    output [11:0] envelope_out 
);
    localparam DATA_WIDTH    = 12;
    localparam FXP_WIDTH     = 24;
    localparam FXP_FRAC_BITS = 12;
    localparam ADC_MIDPOINT  = 12'd2048;
    
    reg [FXP_WIDTH-1:0] envelope_q = 0;
    
    wire [DATA_WIDTH-1:0] abs_input;
    assign abs_input = (mic_in >= ADC_MIDPOINT) ? (mic_in - ADC_MIDPOINT) : (ADC_MIDPOINT - mic_in);
    
    // Pipeline registers for each stage
    reg [FXP_WIDTH-1:0]  alpha_selected_p1;
    reg [FXP_WIDTH-1:0]  input_fxp_p1;
    reg [FXP_WIDTH-1:0]  envelope_q_p1;
    
    reg [FXP_WIDTH*2-1:0] term1_p2, term2_p2; 
    
    reg [FXP_WIDTH*2-1:0] sum_p3;

    always @(posedge clk) begin
        if (reset) begin
            envelope_q <= 0;
            // You can also reset the pipeline registers to 0 here if you want
        end else begin

            // Does fast work and prepares inputs for the next stage.
            input_fxp_p1 <= {abs_input, {FXP_FRAC_BITS{1'b0}}};
            envelope_q_p1 <= envelope_q;
            
            if ({abs_input, {FXP_FRAC_BITS{1'b0}}} > envelope_q) begin
                alpha_selected_p1 <= ATTACK;
            end else begin
                alpha_selected_p1 <= RELEASE;
            end
            

            // Performs the two slow 24x24 multiplications in parallel.
            // Each multiplier gets a full clock cycle.
            term1_p2 <= ({1'b1, {(FXP_WIDTH-1){1'b0}}} - alpha_selected_p1) * input_fxp_p1;
            term2_p2 <= alpha_selected_p1 * envelope_q_p1;
            

            // Performs the single slow 48-bit addition.
            // The adder gets its own full clock cycle.
            sum_p3 <= term1_p2 + term2_p2;
            

            // Performs the fast shift and updates the output register.
            envelope_q <= sum_p3 >> FXP_FRAC_BITS;
        end
    end
    
    assign envelope_out = envelope_q[FXP_WIDTH-1:FXP_FRAC_BITS];
endmodule