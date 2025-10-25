module debouncer(
  input clk,
  input rst,
  input noisy,
  output reg clean
);
  reg [15:0] count;
  reg new;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      new <= 0;
      clean <= 0;
      count <= 0;
    end else begin
      if (noisy != new) begin
        new <= noisy;
        count <= 0;
      end else if (count == 16'hFFFF) begin
        clean <= new;
      end else begin
        count <= count + 1;
      end
    end
  end
endmodule