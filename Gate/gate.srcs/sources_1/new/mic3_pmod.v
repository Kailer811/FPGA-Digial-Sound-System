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
    localparam IDLE    = 2'b00;
    localparam PRE     = 2'b01;
    localparam WORKING = 2'b11;
    localparam POST    = 2'b10;
    
    // Internal signals and registers
    reg [1:0] state = IDLE;
    reg [3:0] transaction_counter; 
    reg [15:0] rx_buff;
    
    // State wires for readability
    wire in_IDLE    = (state == IDLE);
    wire in_PRE     = (state == PRE);
    wire in_WORKING = (state == WORKING);
    wire in_POST    = (state == POST);
    
    // Improved new_data pulse generation
    // Pulse high for one cycle when entering IDLE from POST
    reg prev_state_post;
    always @(posedge clk) begin
        if (reset) begin
            prev_state_post <= 1'b0;
        end else begin
            prev_state_post <= in_POST;
        end
    end
    assign new_data = prev_state_post & in_IDLE;
    
    // State machine
    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
        end else begin
            case(state)
                IDLE:    state <= read ? PRE : IDLE;
                PRE:     state <= WORKING;
                WORKING: state <= (transaction_counter == 4'd15) ? POST : WORKING;
                POST:    state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end
    
    // Edge detection for ESclk
    reg  ESclk_dly;
    wire ESclk_posedge;
    wire ESclk_negedge;
    
    always @(posedge clk) begin
        if (reset) begin
            ESclk_dly <= 1'b0;
        end else begin
            ESclk_dly <= ESclk;
        end
    end
    
    assign ESclk_posedge = ~ESclk_dly & ESclk;
    assign ESclk_negedge = ESclk_dly & ~ESclk;
    
    // Transaction counter
    always @(posedge clk) begin
        if (reset || in_PRE) begin
            transaction_counter <= 4'd0;
        end else if (in_WORKING && ESclk_negedge) begin
            transaction_counter <= transaction_counter + 4'd1;
        end
    end
    
    // Shift register to capture MISO data
    always @(posedge clk) begin
        if (reset) begin
            rx_buff <= 16'd0;
        end else if (in_WORKING && ESclk_posedge) begin
            rx_buff <= {rx_buff[14:0], MISO};
        end
    end
    
    // Latch Audio Data when transaction completes
    always @(posedge clk) begin
        if (reset) begin
            audio <= 12'd2048; // Initialize to midpoint (silence)
        end else if (in_POST) begin
            // The 12 data bits follow 3 leading zeros in a 16-bit frame
            // They end up in bits [12:1] of the buffer
            audio <= rx_buff[12:1];
        end
    end
    
    // Chip select is active low (low during transaction)
    assign CS = in_IDLE;
    
    // SCLK is only active during the WORKING state
    assign SCLK = in_WORKING ? ESclk : 1'b1;
    
endmodule