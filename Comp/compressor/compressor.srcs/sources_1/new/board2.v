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


module board2(
    clk, rst,
    miso, cs, sclk,// P3, P1, P4
    
    sw, btnR, led,

    sync_dac, sclk_dac, sdata_dac, sdata_dac2 //P1, P4, __ , P2-3
    );
  input clk, rst, miso;
  output cs, sclk;

  input [2:0] sw, btnR;
  output [15:0] led;

  output sync_dac, sclk_dac, sdata_dac, sdata_dac2; 

  wire [11:0] audio;
  wire new_data;
  wire read, single;
  wire [11:0] out_audio;
  wire [11:0] new_audio;
  wire [11:0] comp_audio;
  wire [11:0] eq_audio;
  wire [11:0] gate_audio;
  wire [11:0] fx_audio;
  wire [11:0] out_2_audio;
  wire [11:0] out_3_audio;
  wire [11:0] out_4_audio;

  assign read = single | sw[0];
  
  reg [2:0] spi_div;
  always @(posedge clk) spi_div <= spi_div + 3'd1;
  wire ext_spi_clk = spi_div[2]; // 100 MHz / 8 = 12.5 MHz

  //Monitor audio from LEDs
  assign led[0]  = (out_audio > 12'd241);
  assign led[1]  = (out_audio > 12'd482);
  assign led[2]  = (out_audio > 12'd723);
  assign led[3]  = (out_audio > 12'd964);
  assign led[4]  = (out_audio > 12'd1205);
  assign led[5]  = (out_audio > 12'd1446);
  assign led[6]  = (out_audio > 12'd1686);
  assign led[7]  = (out_audio > 12'd1927);
  assign led[8]  = (out_audio > 12'd2168);
  assign led[9]  = (out_audio > 12'd2409);
  assign led[10] = (out_audio > 12'd2650);
  assign led[11] = (out_audio > 12'd2891);
  assign led[12] = (out_audio > 12'd3132);
  assign led[13] = (out_audio > 12'd3373);
  assign led[14] = (out_audio > 12'd3614);
  assign led[15] = (out_audio > 12'd3855);
  
  mic3 uut(clk, rst, ext_spi_clk, sclk, cs, miso, read, audio, new_data);
  equalizer eq (clk,rst,new_data,audio,eq_audio);
  assign out_audio = sw[1]? eq_audio : audio;
  
  compression3 comp (sw[2],clk, rst, new_data, out_audio, comp_audio);
  assign out_2_audio = (sw[2]) ? comp_audio : out_audio;
  
  gate gt (clk,rst ,new_data,out_2_audio,gate_audio);
  assign out_3_audio = (sw[3]) ? gate_audio : out_2_audio;
  
  fx fx (clk, rst ,new_data, out_3_audio, fx_audio);
  assign out_4_audio = (sw[4] ? fx_audio : out_3_audio);
  
  amp2 amp(clk, rst, out_3_audio, sync_dac, sclk_dac, sdata_dac, sdata_dac2);
endmodule