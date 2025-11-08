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
    localparam [FXP_WIDTH-1:0] ONE_FXP = 24'h001000;
    
    // Noise floor threshold (suppress values below ~-52dB)
    localparam NOISE_FLOOR = 12'd5;
    
    reg [FXP_WIDTH-1:0] envelope_q = 0;
    
    //==========================================================
    // 1. Safe rectification with CLAMPING to avoid overflow near ADC max/min
    //==========================================================
    wire [12:0] abs_raw_ext = (mic_in >= ADC_MIDPOINT) ? 
                              (mic_in - ADC_MIDPOINT) : 
                              (ADC_MIDPOINT - mic_in);
    // Clamp to prevent 12-bit overflow
    //wire [11:0] abs_input_raw = (abs_raw_ext > 12'd2047) ? 12'd2047 : abs_raw_ext[11:0];
    wire [13:0] abs_x2_full = {abs_raw_ext, 1'b0};                       
    wire [11:0] abs_input_raw = (|abs_x2_full[13:12])? 12'hFFF : abs_x2_full[11:0];           
    // Apply noise floor suppression
    wire [11:0] abs_input = (abs_input_raw < NOISE_FLOOR) ? 12'd0 : abs_input_raw;
    
    //==========================================================
    // 2. Convert to fixed point
    //==========================================================
    wire [FXP_WIDTH-1:0] input_fxp;
    assign input_fxp = {abs_input, {FXP_FRAC_BITS{1'b0}}};
    
    //==========================================================
    // 3. Select alpha based on envelope rise/fall
    //==========================================================
    wire [FXP_WIDTH-1:0] alpha_selected;
    assign alpha_selected = (input_fxp > envelope_q) ? ATTACK : RELEASE;
    
    //==========================================================
    // 4. Pipeline stages for stable fixed-point EMA
    //==========================================================
    reg [FXP_WIDTH-1:0] alpha_p1;
    reg [FXP_WIDTH-1:0] input_fxp_p1;
    reg [FXP_WIDTH-1:0] envelope_q_p1;
    
    reg [FXP_WIDTH*2-1:0] term1_p2, term2_p2; 
    reg [FXP_WIDTH*2-1:0] sum_p3;
    
    always @(posedge clk) begin
        if (reset) begin
            envelope_q <= 0;
            alpha_p1 <= 0;
            input_fxp_p1 <= 0;
            envelope_q_p1 <= 0;
            term1_p2 <= 0;
            term2_p2 <= 0;
            sum_p3 <= 0;
        end else begin
            // Stage 1: latch input and alpha
            alpha_p1 <= alpha_selected;
            input_fxp_p1 <= input_fxp;
            envelope_q_p1 <= envelope_q;
            
            // Stage 2: multiply
            term1_p2 <= (ONE_FXP - alpha_p1) * input_fxp_p1;
            term2_p2 <= alpha_p1 * envelope_q_p1;
            
            // Stage 3: sum
            sum_p3 <= term1_p2 + term2_p2;
            
            // Stage 4: update envelope (clamped)
            envelope_q <= (sum_p3 >> FXP_FRAC_BITS);
        end
    end
    
    //==========================================================
    // 5. Safe clamping and noise suppression for output
    //==========================================================
    wire [11:0] envelope_raw = envelope_q[FXP_WIDTH-1:FXP_FRAC_BITS];
    // Clamp to 12-bit range to avoid top-end wraparound
    // wire [11:0] envelope_clamped = (envelope_raw > 12'd2047) ? 12'd2047 : envelope_raw;
    
    assign envelope_out = (envelope_raw < NOISE_FLOOR) ? 12'd0 : envelope_raw; 
    
endmodule