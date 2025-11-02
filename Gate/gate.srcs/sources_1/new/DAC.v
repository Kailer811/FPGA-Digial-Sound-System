// ========================================
// Single DAC Controller (da2)
// ========================================
module da2(
  input clk,
  input rst,
  input SCLK,
  output SDATA,
  output reg SYNC,
  output reg working,
  input [1:0] chmode,
  input [11:0] value,
  input update);
  
  reg count;
  reg contCount;
  reg [3:0] counter;
  wire [15:0] SDATAbuff_cont;
  reg [15:0] SDATAbuff;

  assign SDATAbuff_cont = {2'd0, chmode, value};
  assign SDATA = SDATAbuff[15];
  
  always@(posedge SCLK or posedge SYNC) begin
    if(SYNC) begin
      SDATAbuff <= SDATAbuff_cont;
    end else begin
      SDATAbuff <= (count) ? {SDATAbuff[14:0], 1'b0} : SDATAbuff;
    end
  end

  always@(posedge clk or posedge rst) begin
    if(rst) begin
      count <= 1'b0;
    end else case(count)
      1'b0: count <= SCLK & contCount;
      1'b1: count <= (counter != 4'd0) | contCount;
    endcase
  end
  
  always@(posedge clk or posedge SYNC) begin
    if(SYNC) begin
      contCount <= 1'b1;
    end else begin
      contCount <= working & contCount & (counter != 4'd15);
    end
  end
  
  always@(posedge clk or posedge rst) begin
    if(rst) begin
      working <= 1'b0;
    end else case(working)
      1'b0: working <= SYNC;
      1'b1: working <= (counter != 4'd0) | contCount;
    endcase
  end
  
  always@(posedge clk or posedge rst) begin
    if(rst) begin
      SYNC <= 1'b0;
    end else case(SYNC)
      1'b0: SYNC <= update & ~(contCount | count);
      1'b1: SYNC <= 1'b0;
    endcase
  end
  
  always@(negedge SCLK or posedge SYNC) begin
    if(SYNC) begin
      counter <= 4'd0;
    end else begin
      counter <= counter + {3'd0, count};
    end
  end 
endmodule

// ========================================
// Auto Update Controller
// ========================================
module da2AutoUpdate(
  input clk,
  input rst,
  input SYNC,
  output update,
  input [1:0] chmode,
  input [11:0] value);
  
  reg [1:0] chmode_reg;
  reg [11:0] value_reg;

  assign update = (chmode != chmode_reg) | (value != value_reg);

  always@(posedge SYNC or posedge rst) begin
    if(rst) begin
      chmode_reg <= 2'd0;
      value_reg <= 12'd0;
    end else begin
      chmode_reg <= chmode;
      value_reg <= value;
    end
  end
endmodule

// ========================================
// Clock Divider for DAC
// ========================================
module clkDiv25en(
  input clk,
  input rst,
  input en,
  output reg SCLK);
  
  reg clk_m;

  // Divide by 2: 100 MHz -> 50 MHz
  always@(posedge clk) begin
    if(~en) begin
      clk_m <= 1'b0;
    end else begin
      clk_m <= ~clk_m;
    end
  end
  
  // Divide by 2: 50 MHz -> 25 MHz
  always@(posedge clk_m or negedge en) begin
    if(~en) begin
      SCLK <= 1'b0;
    end else begin
      SCLK <= ~SCLK;
    end
  end
endmodule

