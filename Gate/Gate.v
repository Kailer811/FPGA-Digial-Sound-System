`timescale 1ns / 1ps

module Top(
    input clk,
    input reset, // btnC
    input MISO,// master in slave out
    input [7:0] sw,
    output SCLK,CS, // serial clock and chip select
    output DAC_SCLK, // DAC Serial Clock
    output DAC_MOSI, // DAC Data (Master Out, Slave In)
    output DAC_SYNC  // DAC Sync/Chip Select
    );
    //=====================
    // Params and Constants
    //=====================
    localparam DATA_WIDTH = 12;
    localparam FXP_WIDTH  = 24;
    localparam ADC_MIDPOINT = 12'd2048; // unsigned to signed conversion
    
    localparam [FXP_WIDTH-1:0] ALPHA_ATTACK_FXP = 24'h00100; // fast attack
    //=====================
    // internal wires
    //=====================
    wire new_data_ready;
    wire spi_clk;
    wire [11:0] raw_audio_data;
    wire signed [DATA_WIDTH-1:0] signed_mic_in; // crucial converted signal
    wire signed [11:0] processed_audio_out;
    wire [11:0] open_threshold_wire;
    wire [11:0] close_threshold_wire;
    wire [23:0] release_time_wire;
    wire [11:0] envelope_level;
    wire dac_spi_clk;
    wire dac_update_signal;
    wire dac_is_working;
    wire [11:0] unsigned_dac_value;
    //=====================  
    // Generate SPI clock @ 12.5 MHz
    //=====================
    reg [2:0] clk_div_ctr = 3'b0;
    always @(posedge clk) begin
        if (reset) begin
            clk_div_ctr <= 3'b0;
        end else begin
            clk_div_ctr <= clk_div_ctr + 1;
        end
    end
    assign spi_clk = clk_div_ctr[2]; // clk/8
    //====================
    //convert unsigned to signed audio
    //====================
    assign signed_mic_in = raw_audio_data - ADC_MIDPOINT;
    assign DAC_SCLK = dac_spi_clk;
 //   assign raw_audio_out = raw_audio_data;
    //====================
    //mic3 PMOD inst
    //====================
    mic3 mic3_inst (
        .clk (clk),
        .reset (reset),
        .ESclk (spi_clk),
        .MISO  (MISO),
        .SCLK  (SCLK),
        .CS    (CS),
        .read (1'b1),
        .audio (raw_audio_data),
        .new_data(new_data_ready)
    );
    
    //====================
    //envelope detector inst
    //====================
    envelope_detector env_inst(
        .clk       (clk),
        .reset     (reset),
        .signed_mic_in (signed_mic_in),
        .ATTACK (ALPHA_ATTACK_FXP),
        .RELEASE (release_time_wire),
        .envelope_out (envelope_level)
    );
    //====================
    //control logic inst
    //====================
    ControlLogic con_inst(
        .clk (clk),
        .sw  (sw),
        .open_threshold (open_threshold_wire),
        .close_threshold (close_threshold_wire),
        .release_time     (release_time_wire)
    );
    //===================
    //Audio gate core
    //===================
    AudioGate_Core main_inst(
        .clk (clk),
        .reset (reset),
        .signed_mic_in (signed_mic_in),
        .envelope_in (envelope_level),
        .open_threshold (open_threshold_wire),
        .close_threshold (close_threshold_wire),
        .audio_output (processed_audio_out)
    );     
    assign unsigned_dac_value = processed_audio_out + 12'd2048;

    clkDiv25en dac_clk_gen_inst (
        .clk  (clk),            // Your 100MHz system clock
        .rst  (reset),
        .en   (dac_is_working), // Only generate a clock when the DAC is busy
        .SCLK (dac_spi_clk)     // The resulting 25MHz clock
    );
    
    da2AutoUpdate dac_updater_inst (
        .clk    (clk),
        .rst    (reset),
        .SYNC   (DAC_SYNC),           // Feedback from the main driver
        .update (dac_update_signal),  // Output to the main driver
        .chmode (2'b00),              // Channel enabled
        .value  (unsigned_dac_value)  // The audio data to check
    );
    da2 dac_driver_inst (
        .clk     (clk),
        .rst     (reset),
        .SCLK    (dac_spi_clk),        // The 25MHz clock from the generator
        .SDATA   (DAC_MOSI),           // The serial data output pin
        .SYNC    (DAC_SYNC),           // The chip select output pin
        .working (dac_is_working),     // Lets the clock generator know when it's busy
        .chmode  (2'b00),              // Channel enabled
        .value   (unsigned_dac_value), // The audio data to send
        .update  (dac_update_signal)   // The trigger from the auto-updater
    );
endmodule


`timescale 1ns / 1ps

module mic3(
    input clk,          // Main system clock (e.g., 100MHz)
    input reset,        // System reset
    input ESclk,        // External SPI clock source (e.g., 12.5MHz)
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
    reg [3:0] transaction_counter; // FIX: Counter for SPI bits (0-15)
    reg [15:0] rx_buff;            // FIX: Buffer for 16-bit SPI transaction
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

    //==============================================
    // FIX 1: State Machine Logic (FSM)
    // Corrected the transitions and removed fragile logic.
    //==============================================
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

    //==============================================
    // FIX 2: Transaction Counter Logic
    // Added logic to reset and increment the counter.
    //==============================================
    reg  SCLK_dly;
    wire SCLK_posedge;

    // Edge detector to safely increment counter in the main 'clk' domain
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
    // FIX 3: SPI Data Capture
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

`timescale 1ns / 1ps

module ControlLogic(
    input clk,
    input [7:0] sw,
    output reg [11:0] open_threshold,
    output reg [11:0] close_threshold,
    output reg [23:0] release_time
    );
    // Integer Value = 2047 * 10^(dBFS / 20) this formula calculates the 
    localparam HIGH   = 12'd73;
    localparam MEDIUM = 12'd20;
    localparam LOW    = 12'd6;
    localparam MIN    = 12'd2;
    // params for release
    localparam SLOW_REL = 24'hFFF9B0;
    localparam MED_REL  = 24'hFFF2F1;
    localparam FAST_REL = 24'hFFBC72;
    localparam ZERO_REL = 24'h0;
    
    // Mapping Switches to Parameters
    always @(*) begin
        case (sw[2:0])
            3'b000:  open_threshold = MIN;
            3'b001:  open_threshold = LOW;
            3'b010:  open_threshold = MEDIUM;
            3'b100:  open_threshold = HIGH;
            default: open_threshold = MEDIUM;
    endcase
        close_threshold = (open_threshold*3)/4; // gap between open and close levels
        case (sw[4:3])
            2'b00:   release_time = SLOW_REL;           
            2'b01:   release_time = MED_REL;           
            2'b10:   release_time = FAST_REL;           
            2'b11:   release_time = ZERO_REL;
            default: release_time = MED_REL;  
        endcase        
    end
endmodule


module envelope_detector(input clk, reset, input signed [11:0] signed_mic_in, input [23:0] ATTACK, input [23:0] RELEASE, output [11:0] envelope_out );
    localparam DATA_WIDTH    = 12;
    localparam FXP_WIDTH     = 24;
    localparam FXP_FRAC_BITS = 12;
    
    // register to store register value
    reg [FXP_WIDTH-1:0] envelope_q = 0;
    
    //=======================================
    // logic implementation
    //=======================================
    
    // rectify the input signal (take its input value)
    wire [DATA_WIDTH-1:0] abs_input;
    
    // for a 2s complement number, if the msb is 1, the value would be negative
    assign abs_input = (signed_mic_in[DATA_WIDTH-1]) ? -signed_mic_in : signed_mic_in;
    
    // temp values to use within the always block
    reg [FXP_WIDTH-1:0] alpha_selected;
    reg [FXP_WIDTH-1:0] input_fxp;
    reg [FXP_WIDTH-1:0] one_minus_alpha;
    reg [FXP_WIDTH*2-1:0] term1, term2; 
    reg [FXP_WIDTH-1:0] new_envelope;   
    
    always @(posedge clk) begin
        if (reset) begin
            envelope_q <= 0;
        end else begin
            // convert 12 bit absooulte input to a 24 bit fixed point format
            input_fxp = {abs_input, {FXP_FRAC_BITS{1'b0}}};
            
            // select the correct alpha based on whether the signal is rising or falling
            if (input_fxp > envelope_q) begin
                alpha_selected = ATTACK;
            end else begin
                alpha_selected = RELEASE;
            end
            
            one_minus_alpha = {1'b1, {(FXP_WIDTH-1){1'b0}}} - alpha_selected;
            
            term1 = one_minus_alpha * input_fxp;
            
            term2 = alpha_selected * envelope_q;
            
            new_envelope = {term1 + term2} >> FXP_FRAC_BITS;
            
            envelope_q <= new_envelope;
            
        end
    end
    
    assign envelope_out = envelope_q[FXP_WIDTH-1:FXP_FRAC_BITS];
endmodule


module AudioGate_Core(
    input clk,
    input reset,
    input signed [11:0] signed_mic_in,
    input [11:0] envelope_in, open_threshold, close_threshold,
    output reg signed [11:0] audio_output
    );
    // define the states for the gate
  
    parameter GATE_CLOSED = 1'b0;
    parameter GATE_OPEN   = 1'b1;
    reg GATE_STATE        = GATE_CLOSED;
    
    //===================================
    // state machine for the gate control
    //===================================
    always @(posedge clk) begin
        if (reset) begin
            GATE_STATE <= GATE_CLOSED;
        end else begin
            case (GATE_STATE)
                GATE_CLOSED: begin
                // to open, the envelope must be rising above the open threshold
                    if (envelope_in >= open_threshold) begin
                        GATE_STATE <= GATE_OPEN;
                    end
                    end
                GATE_OPEN: begin
                    if (envelope_in < close_threshold) begin
                        GATE_STATE <= GATE_CLOSED;
                    end
                end
                default: GATE_STATE <= GATE_CLOSED;
            endcase
        end
    end
    // Implementing the muting logic:
    always @(*) begin
        if (GATE_STATE == GATE_OPEN) 
            begin
                // if the gate is open, then pass the audio through
                audio_output = signed_mic_in;
            end
        else 
            begin
                // if the gate is closed, then mute
                audio_output = 12'd0; // muting
            end
    end
endmodule
