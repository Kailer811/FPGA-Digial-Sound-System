`timescale 1ns / 1ps
//==========================================================
// MID BAND FIR FILTER (2-8kHz) - INTEGER VERSION
// Pipelined MAC for better timing and resource utilization
//==========================================================
module mid_band_fir #(
    parameter integer TAPS = 32,
    parameter integer DATA_WIDTH = 16
)(
    input  wire                        clk,
    input  wire                        rst_n,
    input  wire signed [DATA_WIDTH-1:0] sample_in,
    output reg signed [DATA_WIDTH-1:0] sample_out
);
    reg signed [DATA_WIDTH-1:0] samples [0:TAPS-1];
    integer i;
    
    // Coefficients (unchanged)
    wire signed [10:0] h[0:31];
    assign h[0]  = 11'sd0;
    assign h[1]  = -11'sd7;
    assign h[2]  = 11'sd23;
    assign h[3]  = 11'sd12;
    assign h[4]  = -11'sd17;
    assign h[5]  = -11'sd55;
    assign h[6]  = -11'sd70;
    assign h[7]  = -11'sd47;
    assign h[8]  = -11'sd8;
    assign h[9]  = -11'sd1;
    assign h[10] = -11'sd50;
    assign h[11] = -11'sd115;
    assign h[12] = -11'sd119;
    assign h[13] = -11'sd15;
    assign h[14] = 11'sd158;
    assign h[15] = 11'sd292;
    assign h[16] = 11'sd292;
    assign h[17] = 11'sd158;
    assign h[18] = -11'sd15;
    assign h[19] = -11'sd119;
    assign h[20] = -11'sd115;
    assign h[21] = -11'sd50;
    assign h[22] = -11'sd1;
    assign h[23] = -11'sd8;
    assign h[24] = -11'sd47;
    assign h[25] = -11'sd70;
    assign h[26] = -11'sd55;
    assign h[27] = -11'sd17;
    assign h[28] = 11'sd12;
    assign h[29] = 11'sd23;
    assign h[30] = -11'sd7;
    assign h[31] = 11'sd0;
    
    // Pipelined Multiply-Accumulate (MAC)
    reg [4:0] mac_idx; // Counter for MAC operations (0 to TAPS-1)
    reg signed [31:0] mac_acc; // Accumulator for products (DATA_WIDTH + coeff_width + log2(TAPS))
    reg mac_done; // Flag to indicate when all MAC operations for a sample are complete

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < TAPS; i = i + 1) begin
                samples[i] <= 16'sd0;
            end
            mac_idx <= 0;
            mac_acc <= 32'sd0;
            mac_done <= 1'b0;
            sample_out <= 16'sd0;
        end else begin
            mac_done <= 1'b0; // Clear at the start of each cycle

            // Shift samples in on the first MAC cycle (mac_idx == 0) for a new input
            // Or only shift when a new sample is actually *applied* to the filter
            samples[0] <= sample_in;
            for (i = 1; i < TAPS; i = i + 1) begin
                samples[i] <= samples[i-1];
            end

            // MAC pipeline
            if (mac_idx == 0) begin
                // Start a new accumulation for the *current* set of shifted samples
                mac_acc <= $signed(samples[0]) * $signed(h[0]); // First product
            end else begin
                // Continue accumulation
                mac_acc <= mac_acc + ($signed(samples[mac_idx]) * $signed(h[mac_idx]));
            end

            // Increment MAC index
            if (mac_idx == TAPS - 1) begin
                mac_idx <= 0; // Reset for next sample's accumulation
                mac_done <= 1'b1; // Mark as done for this sample's accumulation
            end else begin
                mac_idx <= mac_idx + 1;
            end

            // Output when accumulation is complete for a sample
            if (mac_done) begin
                // Saturation and division by 1024 (>>> 10)
                if (mac_acc > 32'sd33553408) // Roughly 32767 * 1024
                    sample_out <= 16'sd32767;
                else if (mac_acc < -32'sd33554432) // Roughly -32768 * 1024
                    sample_out <= -16'sd32768;
                else
                    sample_out <= mac_acc >>> 10;
            end
        end
    end
endmodule