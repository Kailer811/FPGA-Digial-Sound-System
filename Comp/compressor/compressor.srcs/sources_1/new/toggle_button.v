module toggle_button(
    input  wire clk,
    input  wire rst,
    input  wire btn,              // raw button input
    output reg  state = 1'b0      // toggled output
);
    // 100 MHz × 0.005 s = 500,000 cycles for 5 ms debounce
    

    reg [19:0] counter = 0;       // enough bits for 500k (2^19 = 524,288)
    reg btn_sync = 0;
    reg btn_prev = 0;
    reg btn_stable = 0;
    reg btn_stable_prev = 0;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            counter          <= 20'd0;
            btn_sync         <= 1'b0;
            btn_prev         <= 1'b0;
            btn_stable       <= 1'b0;
            btn_stable_prev  <= 1'b0;
            state            <= 1'b0;
        end else begin
            
            btn_sync <= btn;

            
            if (btn_sync == btn_prev) begin
                if (counter < 500000)
                    counter <= counter + 1;
                else
                    btn_stable <= btn_sync;
            end else begin
                counter <= 0;
            end

            
            if (btn_stable && !btn_stable_prev)
                state <= ~state;

            // 4) store previous states
            btn_prev        <= btn_sync;
            btn_stable_prev <= btn_stable;
        end
    end
endmodule