`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/17/2025 11:07:22 AM
// Design Name: 
// Module Name: mix2aud
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module mix2aud(
    input clk,
    input sample,
    input signed [15:0] a,
    input signed [15:0] b,
    input signed [15:0] mix,
    output reg signed [15:0] audio_out
    );
    localparam signed [15:0] ONE = 16'sh7FFF;
    function signed [31:0] multiply (input signed [15:0] A, input signed [15:0] B);
        reg signed [47:0] product;
        begin
            product = A*B;
            multiply = product >>> 15;
        end
    endfunction
    reg signed [31:0] s;
    always @ (posedge clk) if (sample) begin
        s = multiply(a, ONE-mix) + multiply(b, ONE-mix);
        audio_out <= (s > 32767) ? 16'7FFF : (s < -32768) ? 16'sh8000 : s[15:0];
    end
endmodule
