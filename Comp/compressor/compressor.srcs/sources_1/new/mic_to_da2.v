`timescale 1ns / 1ps

module mic3_to_da2(
  input  wire clk,       // 100 MHz Basys3 clock
  input  wire rst,       // active-high sync reset
  // PMOD MIC3 SPI pins
  input  wire MIC3_MISO,
  output wire MIC3_CS,
  output wire MIC3_SCLK,
  // PMOD DA2 SPI pins
  output wire DA2_SCLK,
  output wire DA2_SDATA,
  output wire DA2_SYNC
);
  // -----------------------------
  // 1) Generate a safe SPI clock
  // -----------------------------
  // Keep it modest (e.g. ~1.5625 MHz) so both MIC3 ADC and DA2 DAC are happy.
  // Divide 100 MHz by 64 ? 1.5625 MHz
  reg [5:0] div_cntr = 0;
  reg       spi_clk  = 0;
  always @(posedge clk) begin
    div_cntr <= div_cntr + 1'b1;
    spi_clk  <= div_cntr[5]; // toggle every 32 ticks -> f = 100e6/64
  end

  // Use the same SPI clock for MIC3 and DA2
  assign MIC3_SCLK = spi_clk;
  assign DA2_SCLK  = spi_clk;

  // -----------------------------
  // 2) MIC3 ADC: free-run capture
  // -----------------------------
  wire [11:0] audio_u12;
  wire        new_data;

  // Hold read=1 to continuously sample; ext_spi_clk drives the ADC serially
  mic3 mic_if (
    .clk         (clk),
    .rst         (rst),
    .ext_spi_clk (spi_clk),
    .SCLK        (),   // some mic3.v versions export SCLK; if so, ignore and use MIC3_SCLK assign above
    .CS          (MIC3_CS),
    .MISO        (MIC3_MISO),
    .read        (1'b1),        // continuous convert
    .audio       (audio_u12),   // unsigned 12-bit 0..4095
    .new_data    (new_data)
  );

  // -----------------------------
  // 3) DA2 DAC: drive same value
  // -----------------------------
  // Channel mode 2'b00 = enabled (per your da2.v)
  // We'll just mirror MIC3 samples to the DAC.
  // Update the DAC on each new_data strobe.
  wire [1:0] chmode = 2'b00;

  da2 dac_if (
    .clk     (clk),
    .rst     (rst),
    .SCLK    (DA2_SCLK),     // use same SPI clock
    .SDATA   (DA2_SDATA),
    .SYNC    (DA2_SYNC),
    .working (),
    .chmode  (chmode),
    .value   (audio_u12),
    .update  (new_data)      // tell DAC to ship 16 bits whenever a fresh sample arrives
  );

endmodule