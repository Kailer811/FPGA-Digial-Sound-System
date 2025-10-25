`timescale 1ns / 1ps

module mic3(
    input clk,          // Main system clock 
    input reset,        // System reset
    input ESclk,        // External SPI clock source 
    input MISO,         // Data from microphone
    input read,         // Signal to start a new reading
    output SCLK,        // Generated SPI clock to microphone
    output CS,          // Chip Select
    output new_data,    // Pulse indicating new audio data is ready
    output reg [11:0] audio // 12-bit audio output
);

    // State machine parameters
    localparam IDLE = 2'b00;
    localparam PRE = 2'b01;
    localparam WORKING = 2'b11;
    localparam POST = 2'b10;
    
    // Internal signals and registers
    reg [1:0] state = IDLE;
    reg [3:0] transaction_counter; 
    reg [15:0] rx_buff;           
    reg last_POST;

    // State wires for readability
    wire in_IDLE    = (state == IDLE);
    wire in_PRE     = (state == PRE);
    wire in_WORKING = (state == WORKING);
    wire in_POST    = (state == POST);

    // Generate a single-cycle pulse when a transaction finishes
    assign new_data = last_POST & in_IDLE;
    always @(posedge clk) begin
        last_POST <= in_POST;
    end

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
        end else begin
            case(state)
                IDLE:    state <= read ? PRE : IDLE;
                PRE:     state <= WORKING; // Unconditional transition
                WORKING: state <= (transaction_counter == 4'd15) ? POST : WORKING;
                POST:    state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end


    reg  SCLK_dly;
    wire SCLK_posedge;

    // Edge detector to safely increment counter in the main clk domain
    always @(posedge clk) SCLK_dly <= SCLK;
    assign SCLK_posedge = ~SCLK_dly & SCLK;

    always @(posedge clk) begin
        if (reset || in_PRE) begin // Reset counter before transaction starts
            transaction_counter <= 4'd0;
        end else if (in_WORKING && SCLK_posedge) begin
            transaction_counter <= transaction_counter + 1;
        end
    end

    //==============================================
    // Shift register to capture MISO data. Sized to 16 bits.
    //==============================================
    always @(posedge SCLK or posedge reset) begin
        if (reset) begin
            rx_buff <= 16'd0;
        end else begin
            rx_buff <= {rx_buff[14:0], MISO}; // Shift in new bit
        end
    end

    //==============================================
    // Latch Audio Data & Control SPI signals
    //==============================================
    always @(posedge clk) begin
        if (in_POST) begin
            // The 12 data bits follow 3 leading zeros in a 16-bit frame.
            // They end up in bits [12:1] of the buffer.
            audio <= rx_buff[12:1];
        end
    end

    // Chip select is active low. It's low during PRE, WORKING, and POST states.
    assign CS = in_IDLE;
    
    // SCLK is only active during the WORKING state.
    assign SCLK = in_WORKING ? ESclk : 1'b1;

endmodule