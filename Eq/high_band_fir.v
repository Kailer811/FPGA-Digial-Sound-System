`timescale 1ns / 1ps
//==========================================================
// HIGH BAND FIR FILTER (8-20kHz)
// Coefficients scaled by 65536 (2^16)
//==========================================================
module high_band_fir #(
    parameter integer TAPS = 32,
    parameter integer DATA_WIDTH = 16
)(
    input  wire                        clk,
    input  wire                        rst_n,
    input  wire signed [DATA_WIDTH-1:0] sample_in,
    output wire signed [DATA_WIDTH-1:0] sample_out
);
    reg signed [DATA_WIDTH-1:0] samples [0:TAPS-1];
    integer i;
    wire signed [15:0] h[0:31];
    
    // Coefficients multiplied by 65536 (2^16)
    assign h[0]  = -16'sd591;      // -0.009011504658778959 × 65536
    assign h[1]  = 16'sd1088;      //  0.01660149132313697 × 65536
    assign h[2]  = -16'sd1125;     // -0.017170933693486608 × 65536
    assign h[3]  = 16'sd2771;      //  0.04229559512198951 × 65536
    assign h[4]  = -16'sd3216;     // -0.04907704095047428 × 65536
    assign h[5]  = 16'sd3673;      //  0.05605074912200368 × 65536
    assign h[6]  = -16'sd6622;     // -0.10104064460202376 × 65536
    assign h[7]  = 16'sd5512;      //  0.08410560079541257 × 65536
    assign h[8]  = -16'sd7260;     // -0.11075621563914807 × 65536
    assign h[9]  = 16'sd10308;     //  0.15729357625088344 × 65536
    assign h[10] = -16'sd5949;     // -0.09076838157077244 × 65536
    assign h[11] = 16'sd11723;     //  0.17887551403453533 × 65536
    assign h[12] = -16'sd11773;    // -0.1796570544571776 × 65536
    assign h[13] = 16'sd4598;      //  0.07016408990791888 × 65536
    assign h[14] = -16'sd28971;    // -0.442026903269967 × 65536
    assign h[15] = 16'sd25867;     //  0.39460543918381646 × 65536
    assign h[16] = 16'sd25867;     //  0.39460543918381646 × 65536
    assign h[17] = -16'sd28971;    // -0.442026903269967 × 65536
    assign h[18] = 16'sd4598;      //  0.07016408990791888 × 65536
    assign h[19] = -16'sd11773;    // -0.1796570544571776 × 65536
    assign h[20] = 16'sd11723;     //  0.17887551403453533 × 65536
    assign h[21] = -16'sd5949;     // -0.09076838157077244 × 65536
    assign h[22] = 16'sd10308;     //  0.15729357625088344 × 65536
    assign h[23] = -16'sd7260;     // -0.11075621563914807 × 65536
    assign h[24] = 16'sd5512;      //  0.08410560079541257 × 65536
    assign h[25] = -16'sd6622;     // -0.10104064460202376 × 65536
    assign h[26] = 16'sd3673;      //  0.05605074912200368 × 65536
    assign h[27] = -16'sd3216;     // -0.04907704095047428 × 65536
    assign h[28] = 16'sd2771;      //  0.04229559512198951 × 65536
    assign h[29] = -16'sd1125;     // -0.017170933693486608 × 65536
    assign h[30] = 16'sd1088;      //  0.01660149132313697 × 65536
    assign h[31] = -16'sd591;      // -0.009011504658778959 × 65536
    
    reg signed [DATA_WIDTH+19:0] acc;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < TAPS; i = i + 1)
                samples[i] <= 16'sd0;
        end
        else begin
            samples[0] <= sample_in;
            for (i = 1; i < TAPS; i = i + 1)
                samples[i] <= samples[i-1];
        end
    end
    
    always @(*) begin
        acc = 0;
        for (i = 0; i < TAPS; i = i + 1) begin
            acc = acc + (samples[i] * h[i]);
        end
    end
    
    assign sample_out = acc >>> 16;
endmodule