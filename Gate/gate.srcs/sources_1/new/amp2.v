module amp2(
    input clk,
    input reset,
    input [11:0] audio,
    output sync_dac,
    output sclk_dac,
    output sdata_dac,
    output sdata_dac2
    );
    
    wire update;
    wire sclkdac_en;
    
    // Drive both DAC data pins with same signal
    assign sdata_dac2 = sdata_dac;
    
    da2AutoUpdate dacUpdater(
        .clk(clk),
        .rst(reset),
        .SYNC(sync_dac),
        .update(update),
        .chmode(2'd0),
        .value(audio)
    );
    
    da2 dac(
        .clk(clk), 
        .rst(reset), 
        .SCLK(sclk_dac), 
        .SDATA(sdata_dac), 
        .SYNC(sync_dac), 
        .working(sclkdac_en), 
        .chmode(2'd0), 
        .value(audio), 
        .update(update)
    );
    
    clkDiv25en sclkGEN(
        .clk(clk), 
        .rst(reset), 
        .en(sclkdac_en), 
        .SCLK(sclk_dac)
    );
endmodule