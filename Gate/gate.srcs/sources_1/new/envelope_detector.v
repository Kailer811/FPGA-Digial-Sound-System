//
// MODULE: envelope_detector
//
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
    
    // CHANGED: Logic to handle unsigned offset-binary format
    // The magnitude is the distance from the silent midpoint (2048)
    assign abs_input = (mic_in >= ADC_MIDPOINT) ? (mic_in - ADC_MIDPOINT) : (ADC_MIDPOINT - mic_in);
    
    // temp values to use within the always block
    reg [FXP_WIDTH-1:0] alpha_selected;
    reg [FXP_WIDTH-1:0] input_fxp;
    reg [FXP_WIDTH-1:0] one_minus_alpha;
    reg [FXP_WIDTH*2-1:0] term1, term2; 
    reg [FXP_WIDTH-1:0] new_envelope;   
    
    always @(posedge clk) begin
        if (reset) begin
            envelope_q <= 0;
        end else begin
            // convert 12 bit absolute input to a 24 bit fixed point format
            input_fxp = {abs_input, {FXP_FRAC_BITS{1'b0}}};
            
            // select the correct alpha based on whether the signal is rising or falling
            if (input_fxp > envelope_q) begin
                alpha_selected = ATTACK;
            end else begin
                alpha_selected = RELEASE;
            end
            
            one_minus_alpha = {1'b1, {(FXP_WIDTH-1){1'b0}}} - alpha_selected;
            
            term1 = one_minus_alpha * input_fxp;
            
            term2 = alpha_selected * envelope_q;
            
            new_envelope = {term1 + term2} >> FXP_FRAC_BITS;
            
            envelope_q <= new_envelope;
            
        end
    end
    
    assign envelope_out = envelope_q[FXP_WIDTH-1:FXP_FRAC_BITS];
endmodule