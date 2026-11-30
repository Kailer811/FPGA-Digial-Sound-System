`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/25/2025 01:00:49 PM
// Design Name: 
// Module Name: fx_top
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


module fx_top(
    input clk, rst,
    
    input miso, //P3
    output cs, sclk, //P1, P4
    
    input sw, btnR, fx_en, delay_en, 
    output [15:0] led,
    
    output sync_dac, sclk_dac, sdata_dac, sdata_dac2 //P1, P4, __ , P2-3
    );      
    wire [11:0] audio_in, audio_out, fx_out, delay_out;
    wire new_data;
    wire read, single;
      
    assign read = single | sw;
        
    reg [2:0] spi_div;
    always @(posedge clk) spi_div <= spi_div + 3'd1;
    wire ext_spi_clk = spi_div[2]; // 100 MHz / 8 = 12.5 MHz
    
    //Monitor audio from LEDs
    assign led[0]  = (audio_in > 12'd241);
    assign led[1]  = (audio_in> 12'd482);
    assign led[2]  = (audio_in > 12'd723);
    assign led[3]  = (audio_in > 12'd964);
    assign led[4]  = (audio_in > 12'd1205);
    assign led[5]  = (audio_in > 12'd1446);
    assign led[6]  = (audio_in > 12'd1686);
    assign led[7]  = (audio_in > 12'd1927);
    assign led[8]  = (audio_in > 12'd2168);
    assign led[9]  = (audio_in > 12'd2409);
    assign led[10] = (audio_in > 12'd2650);
    assign led[11] = (audio_in > 12'd2891);
    assign led[12] = (audio_in > 12'd3132);
    assign led[13] = (audio_in > 12'd3373);
    assign led[14] = (audio_in > 12'd3614);
    assign led[15] = (audio_in > 12'd3855);
    
    mic3 mic(clk, rst, ext_spi_clk, sclk, cs, miso, read, audio_in, new_data);
    Fx_unit unit(clk, rst, new_data, audio_in, fx_out);
    delay_fx delay_unit (clk, new_data, audio_in, delay_out);
    assign audio_out = 
        (delay_en) ? delay_out : 
         (fx_en) ? fx_out : 
        audio_in;
    amp2 amp(clk, rst, audio_out, sync_dac, sclk_dac, sdata_dac, sdata_dac2);
endmodule
