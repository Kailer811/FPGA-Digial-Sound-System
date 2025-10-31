module amp2(
    input clk,
    input reset,
    input [11:0] audio,
    // input MISO_mic, //P3
    // output CS_mic, //P1
    // output SPI_SCLK_mic, //P4
    output sync_dac, //P1
    output sclk_dac, //P4
    output sdata_dac,
    output sdata_dac2 //P2-3
    );
    wire update, new_data, sclkdac_en;

    assign sdata_dac2 = sdata_dac;

    da2AutoUpdate dacUpdater(clk,reset,sync_dac,update,2'd0,audio);
    da2 dac(clk, reset, sclk_dac, sdata_dac, sync_dac, sclkdac_en, 2'd0, audio, update);
    clkDiv25en sclkGEN(clk, reset, sclkdac_en, sclk_dac);
endmodule