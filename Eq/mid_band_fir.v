`timescale 1ns / 1ps

module mid_band_fir #(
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

    // Converted from TFilter output (band-pass 2-8kHz)
    wire signed [15:0] h[0:31];
    
    assign h[0]  = 16'sd4;         //  0.00013 × 32768
    assign h[1]  = -16'sd216;      // -0.00660 × 32768
    assign h[2]  = 16'sd747;       //  0.02281 × 32768
    assign h[3]  = 16'sd385;       //  0.01176 × 32768
    assign h[4]  = -16'sd547;      // -0.01670 × 32768
    assign h[5]  = -16'sd1754;     // -0.05353 × 32768
    assign h[6]  = -16'sd2253;     // -0.06876 × 32768
    assign h[7]  = -16'sd1507;     // -0.04598 × 32768
    assign h[8]  = -16'sd257;      // -0.00785 × 32768
    assign h[9]  = -16'sd44;       // -0.00134 × 32768
    assign h[10] = -16'sd1602;     // -0.04887 × 32768
    assign h[11] = -16'sd3695;     // -0.11280 × 32768
    assign h[12] = -16'sd3823;     // -0.11668 × 32768
    assign h[13] = -16'sd475;      // -0.01450 × 32768
    assign h[14] = 16'sd5071;      //  0.15477 × 32768
    assign h[15] = 16'sd9335;      //  0.28492 × 32768
    assign h[16] = 16'sd9335;      //  0.28492 × 32768
    assign h[17] = 16'sd5071;      //  0.15477 × 32768
    assign h[18] = -16'sd475;      // -0.01450 × 32768
    assign h[19] = -16'sd3823;     // -0.11668 × 32768
    assign h[20] = -16'sd3695;     // -0.11280 × 32768
    assign h[21] = -16'sd1602;     // -0.04887 × 32768
    assign h[22] = -16'sd44;       // -0.00134 × 32768
    assign h[23] = -16'sd257;      // -0.00785 × 32768
    assign h[24] = -16'sd1507;     // -0.04598 × 32768
    assign h[25] = -16'sd2253;     // -0.06876 × 32768
    assign h[26] = -16'sd1754;     // -0.05353 × 32768
    assign h[27] = -16'sd547;      // -0.01670 × 32768
    assign h[28] = 16'sd385;       //  0.01176 × 32768
    assign h[29] = 16'sd747;       //  0.02281 × 32768
    assign h[30] = -16'sd216;      // -0.00660 × 32768
    assign h[31] = 16'sd4;         //  0.00013 × 32768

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