`timescale 1ns / 1ps

module vga_ctrl(
    input clk, // 100MHz // in Standard it's 72 MHz for 1366x768@60Hz but If 100MHz is workable, why not use it?
    input rst, // BTNC
    output hsync, // VGA hsync
    output vsync, // VGA vsync
    output display_on, 
    output [10:0] h_count, // 2^11 = 2048 > 1366
    output [9:0]  v_count // 2^10 = 1024 > 768
);

    // Timing parameters for 1366x768 @ 60Hz VGA
    // This is custom timing, not standard 1366x768@60Hz
    parameter H_DISPLAY = 1366;
    parameter H_FRONT   = 70; // standard is 14
    parameter H_SYNC    = 143; // standard is 56
    parameter H_BACK    = 213; // standard is 64
    parameter H_TOTAL   = 1792; // standard is 1366+14+56+64=1500

    parameter V_DISPLAY = 768; 
    parameter V_FRONT   = 3; // standard is 1
    parameter V_SYNC    = 3; // standard is 3
    parameter V_BACK    = 24; // standard is 28
    parameter V_TOTAL   = 798; // standard is 768+1+3+28=800

    reg [10:0] h_reg = 0;
    reg [9:0]  v_reg = 0;

    // Horizontal
    always @(posedge clk or posedge rst) begin 
        if (rst)
            h_reg <= 0;
        else if (h_reg == H_TOTAL-1) // end of line -> reset
            h_reg <= 0; 
        else // increment horizontal counter
            h_reg <= h_reg + 1;
    end

    // Vertical
    always @(posedge clk or posedge rst) begin
        if (rst)
            v_reg <= 0;
        else if (h_reg == H_TOTAL-1) begin // end of line
            if (v_reg == V_TOTAL-1) // end of frame -> reset
                v_reg <= 0;
            else // increment vertical counter
                v_reg <= v_reg + 1;
        end
    end

    assign h_count = h_reg; // sedn out current h_count
    assign v_count = v_reg; // send out current v_count

    // Sync signals (negative polarity)
    assign hsync = ~((h_reg >= H_DISPLAY+H_FRONT) &&
                     (h_reg <  H_DISPLAY+H_FRONT+H_SYNC)); // hsync active during sync pulse. active low

    assign vsync = ~((v_reg >= V_DISPLAY+V_FRONT) &&
                     (v_reg <  V_DISPLAY+V_FRONT+V_SYNC)); // vsync active during sync pulse. active low

    assign display_on = (h_reg < H_DISPLAY && v_reg < V_DISPLAY); // active when within display area

    // what is sync pulse?
    // sync pulse is the period when the hsync or vsync signal is active (low)
    // during this time, the display is not drawing any pixels
    // it is used to signal the display to start a new line (hsync) or a new frame (vsync)

    // Active Area is when h_count < H_DISPLAY and v_count < V_DISPLAY

endmodule
