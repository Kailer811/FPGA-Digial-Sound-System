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
    
    an, dp, seg,
    
    btnL, btnR, btnU, btnD, btnC,
    
    sw, led,

    sync_dac, sclk_dac, sdata_dac, sdata_dac2 //P1, P4, __ , P2-3
    );
  input clk, rst, miso;
 
  output cs, sclk;
  
  output reg [3:0] an; 
  output reg dp;
  output reg [6:0] seg;
  
  input btnL, btnR, btnU, btnD, btnC;

  input [14:0] sw;
  output [15:0] led;

  output sync_dac, sclk_dac, sdata_dac, sdata_dac2; 
  wire eq_but;
  wire comp_but;
  wire fx_but;
  wire delay_but;
  wire gate_but;
  toggle_button tog_eq (
          .clk(clk),
          .rst(rst),
          .btn(btnU),
          .state(eq_but)
      );
  toggle_button tog_comp (
          .clk(clk),
          .rst(rst),
          .btn(btnR),
          .state(comp_but)
            );
            
  toggle_button tog_gate (
           .clk(clk),
           .rst(rst),
           .btn(btnD),
           .state(gate_but)
           );
    toggle_button tog_fx (
           .clk(clk),
           .rst(rst),
           .btn(btnL),
           .state(fx_but)
           );
    toggle_button tog_delay (
           .clk(clk),
           .rst(rst),
           .btn(btnC),
           .state(delay_but)
             );
  
 
  
  wire [3:0] count;
  clk_count cc (clk,rst,count);
  
  always @(*) begin
      
      an  = 4'b1111;
      seg = 7'b1111111;
      dp  = 1'b1;
  
      case (count)
          0: if (eq_but) begin
                  an  = 4'b1110;
                  seg = 7'b0000110;  
              end
          1: if (comp_but) begin
                  an  = 4'b1101;
                  seg = 7'b1000110;
              end
          2: if (gate_but) begin
                  an  = 4'b1011;
                  seg = 7'b1000010;
              end
          3: 
            if (fx_but && delay_but) begin
                          an = 4'b0111;
                          seg = 7'b0001110;
                          end
            else if  (fx_but) begin
                  an  = 4'b0111;
                  seg = 7'b0101111;
                  end
            
              
          4: 
            if (delay_but && fx_but) begin
                an = 4'b0111;
                seg = 7'b0001110;
            end
            else if (delay_but) begin
                  an  = 4'b0111;
                  seg = 7'b0100001;  
                  
            end
              
      endcase
  end
    
  
  
  wire [11:0] audio;
  wire new_data;
  wire read, single;
  wire [11:0] out_audio;
  wire [11:0] new_audio;
  wire [11:0] comp_audio;
  wire [11:0] eq_audio;
  wire [11:0] gate_audio;
  wire [11:0] fx_audio;
  wire [11:0] delay_audio;
  wire [11:0] out_2_audio;
  wire [11:0] out_3_audio;
  wire [11:0] out_4_audio;
  wire [11:0] out_5_audio;

  assign read = single | sw[14];
  
  reg [2:0] spi_div;
  always @(posedge clk) spi_div <= spi_div + 3'd1;
  wire ext_spi_clk = spi_div[2]; // 100 MHz / 8 = 12.5 MHz

  //Monitor audio from LEDs
  assign led[0]  = (out_5_audio > 12'd241);
  assign led[1]  = (out_5_audio > 12'd482);
  assign led[2]  = (out_5_audio > 12'd723);
  assign led[3]  = (out_5_audio > 12'd964);
  assign led[4]  = (out_5_audio > 12'd1205);
  assign led[5]  = (out_5_audio > 12'd1446);
  assign led[6]  = (out_5_audio > 12'd1686);
  assign led[7]  = (out_5_audio > 12'd1927);
  assign led[8]  = (out_5_audio > 12'd2168);
  assign led[9]  = (out_5_audio > 12'd2409);
  assign led[10] = (out_5_audio > 12'd2650);
  assign led[11] = (out_5_audio > 12'd2891);
  assign led[12] = (out_5_audio > 12'd3132);
  assign led[13] = (out_5_audio > 12'd3373);
  assign led[14] = (out_5_audio > 12'd3614);
  assign led[15] = (out_5_audio > 12'd3855);
  
  mic3 uut(clk, rst, ext_spi_clk, sclk, cs, miso, read, audio, new_data);
  
  audio_equalizer_top eq (clk,rst,sw[14:0],audio,new_data ,eq_audio);
  assign out_audio = (eq_but) ? eq_audio : audio;
  
  compression4 comp (sw [6], sw[7],clk, rst, new_data, out_audio, comp_audio);
  assign out_2_audio = (comp_but) ? comp_audio : out_audio;
  
  gate gt (clk, rst ,new_data, sw[14:0] ,out_2_audio ,gate_audio);
  assign out_3_audio = (gate_but) ? gate_audio : out_2_audio;
  
  Fx_unit fx (clk, rst ,new_data, out_3_audio, fx_audio);
  assign out_4_audio = (fx_but ? fx_audio : out_3_audio);
  
  delay_fx delay (clk,new_data, out_4_audio, delay_audio);
  assign out_5_audio = (delay_but ? delay_audio : out_4_audio);
  
  amp2 amp(clk, rst, out_5_audio, sync_dac, sclk_dac, sdata_dac, sdata_dac2);
endmodule