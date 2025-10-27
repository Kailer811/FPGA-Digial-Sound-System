 `timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/24/2025 04:36:49 PM
// Design Name: 
// Module Name: pmod_test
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


module board(
    clk, rst,
    miso, cs, sclk,// P3, P1, P4
    
    sw, btnR, led,

    sync_dac, sclk_dac, sdata_dac, sdata_dac2 //P1, P4, __ , P2-3
    );
  input clk, rst, miso;
  output cs, sclk;

  input [1:0] sw, btnR;
  output [15:0] led;

  output sync_dac, sclk_dac, sdata_dac, sdata_dac2; 

  wire [11:0] audio;
  wire new_data;
  wire read, single;
  wire [11:0] out_audio;
  wire [11:0] new_audio;

  assign read = single | sw[0];
  
  reg [2:0] spi_div;
  always @(posedge clk) spi_div <= spi_div + 3'd1;
  wire ext_spi_clk = spi_div[2]; // 100 MHz / 8 = 12.5 MHz

  //Monitor audio from LEDs
  assign led[0]  = (audio > 12'd241);
  assign led[1]  = (audio > 12'd482);
  assign led[2]  = (audio > 12'd723);
  assign led[3]  = (audio > 12'd964);
  assign led[4]  = (audio > 12'd1205);
  assign led[5]  = (audio > 12'd1446);
  assign led[6]  = (audio > 12'd1686);
  assign led[7]  = (audio > 12'd1927);
  assign led[8]  = (audio > 12'd2168);
  assign led[9]  = (audio > 12'd2409);
  assign led[10] = (audio > 12'd2650);
  assign led[11] = (audio > 12'd2891);
  assign led[12] = (audio > 12'd3132);
  assign led[13] = (audio > 12'd3373);
  assign led[14] = (audio > 12'd3614);
  assign led[15] = (audio > 12'd3855);
  
  mic3 uut(clk, rst, ext_spi_clk, sclk, cs, miso, read, audio, new_data);
  compression2 comp (clk, rst, new_data, audio, new_audio);
  assign out_audio = (sw[1]) ? new_audio : audio;
  amp2 amp(clk, rst, out_audio, sync_dac, sclk_dac, sdata_dac, sdata_dac2);
endmodule
