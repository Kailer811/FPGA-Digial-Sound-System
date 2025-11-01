`timescale 1ns / 1ps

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
    
    assign h[0]  = -16'sd48;
    assign h[1]  = -16'sd96;
    assign h[2]  = -16'sd192;
    assign h[3]  = -16'sd352;
    assign h[4]  = -16'sd576;
    assign h[5]  = -16'sd864;
    assign h[6]  = -16'sd1184;
    assign h[7]  = -16'sd1504;
    assign h[8]  = -16'sd1792;
    assign h[9]  = -16'sd2016;
    assign h[10] = -16'sd2144;
    assign h[11] = -16'sd2176;
    assign h[12] = -16'sd2112;
    assign h[13] = -16'sd1952;
    assign h[14] = -16'sd1696;
    assign h[15] = -16'sd1344;
    assign h[16] = 16'sd31232;
    assign h[17] = -16'sd1344;
    assign h[18] = -16'sd1696;
    assign h[19] = -16'sd1952;
    assign h[20] = -16'sd2112;
    assign h[21] = -16'sd2176;
    assign h[22] = -16'sd2144;
    assign h[23] = -16'sd2016;
    assign h[24] = -16'sd1792;
    assign h[25] = -16'sd1504;
    assign h[26] = -16'sd1184;
    assign h[27] = -16'sd864;
    assign h[28] = -16'sd576;
    assign h[29] = -16'sd352;
    assign h[30] = -16'sd192;
    assign h[31] = -16'sd96;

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