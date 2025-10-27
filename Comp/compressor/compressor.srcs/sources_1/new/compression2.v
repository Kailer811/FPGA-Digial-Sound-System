module compression2(
  input  clk,
  input  rst,
  input  sample_valid,
  input  [11:0] audio,
  output [11:0] out
);
  localparam signed [13:0] MID   = 14'd2048;
  localparam [13:0]        THRES = 14'd50; 

  wire signed [13:0] x14 = $signed({2'b00, audio}) - $signed(MID);
  wire [13:0] mag14 = x14[13] ? (~x14 + 14'd1) : x14;

  reg signed [13:0] comp_audio;

  always @(posedge clk or posedge rst) begin
    if (rst)
      comp_audio <= 14'd0;
    else if (sample_valid) begin
      if (mag14 > THRES)
        comp_audio <= x14 >>> 3;  
      else
        comp_audio <= x14;  
    end
  end

  // Back to unsigned and clip
  wire signed [13:0] out_signed = comp_audio + $signed(MID);
  wire [13:0] out_clipped = 
      (out_signed < 0) ? 14'd0 :
      (out_signed > 14'd4095) ? 14'd4095 :
      out_signed;

  assign out = out_clipped[11:0];
endmodule
