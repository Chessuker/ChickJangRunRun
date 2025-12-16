`timescale 1ns / 1ps
module ps2_rx(
    input clk,          // System Clk (100MHz)
    input rst,
    input ps2_clk,      
    input ps2_data,     
    output reg [7:0] rx_data,
    output reg rx_done_tick
);

    // --- Synchronization & Filtering ---
    reg [7:0] filter_reg;
    reg f_ps2_clk;
    reg f_ps2_clk_reg;
    
    always @(posedge clk) begin
        if (rst) begin
            filter_reg <= 0;
            f_ps2_clk <= 1;
        end else begin
            filter_reg <= {ps2_clk, filter_reg[7:1]};
            if (filter_reg == 8'b11111111) f_ps2_clk <= 1;
            else if (filter_reg == 8'b00000000) f_ps2_clk <= 0;
        end
    end

    // Falling edge detection
    wire fall_edge = f_ps2_clk_reg & ~f_ps2_clk;
    always @(posedge clk) f_ps2_clk_reg <= f_ps2_clk;

    // --- State Machine ---
    localparam [1:0] idle = 2'b00, dps = 2'b01, load = 2'b10;
    reg [1:0] state_reg, state_next;
    reg [3:0] n_reg, n_next;
    reg [10:0] b_reg, b_next;

    // --- Watchdog Timer (NEW FEATURE) ---
    // ??????????????????????????????????????????? (???? 1ms) ??? reset
    // 100MHz clock -> 1ms = 100,000 cycles
    reg [19:0] watchdog_reg;
    wire watchdog_timeout = (watchdog_reg > 100000); 

    always @(posedge clk) begin
        if (rst) begin
            state_reg <= idle;
            n_reg <= 0;
            b_reg <= 0;
            watchdog_reg <= 0;
        end else begin
            state_reg <= state_next;
            n_reg <= n_next;
            b_reg <= b_next;
            
            // Watchdog Logic
            if (state_reg != idle) 
                watchdog_reg <= watchdog_reg + 1;
            else 
                watchdog_reg <= 0;
        end
    end

    // --- FSM Logic ---
    always @* begin
        state_next = state_reg;
        rx_done_tick = 1'b0;
        n_next = n_reg;
        b_next = b_reg;
        
        // ??? Watchdog ??????? ??? Force ?????????? IDLE ?????
        if (watchdog_timeout) begin
            state_next = idle;
        end else begin
            case (state_reg)
                idle:
                    if (fall_edge) begin // Start bit detected
                        b_next = {ps2_data, b_reg[10:1]};
                        n_next = 4'b1001;
                        state_next = dps;
                    end
                dps: // Data bits
                    if (fall_edge) begin
                        b_next = {ps2_data, b_reg[10:1]};
                        if (n_reg == 0)
                            state_next = load;
                        else
                            n_next = n_reg - 1;
                    end
                load: // Stop bit
                    begin
                        state_next = idle;
                        rx_done_tick = 1'b1;
                    end
            endcase
        end
    end
    
    always @(posedge clk) begin
        if (rx_done_tick) rx_data <= b_reg[8:1];
    end

endmodule