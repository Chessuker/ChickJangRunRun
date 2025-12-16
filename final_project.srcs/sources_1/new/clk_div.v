`timescale 1ns / 1ps

// no used
module clk_div(
    input clk_100mhz, // basys3 clock
    input rst,
    input btn_left_in,     
    input btn_right_in,
    input btn_start_in,
    output clk_pixel,
    output btn_left_sync,
    output btn_right_sync,
    output btn_start_sync
);

    assign clk_pixel = clk_100mhz;

    reg bl1, bl2;
    reg br1, br2;
    reg bs1, bs2;

    always @(posedge clk_100mhz) begin
        if (rst) begin
            bl1 <= 0; bl2 <= 0;
            br1 <= 0; br2 <= 0;
            bs1 <= 0; bs2 <= 0;
        end else begin
            // Stage 1
            bl1 <= btn_left_in;
            br1 <= btn_right_in;
            bs1 <= btn_start_in;
            
            // Stage 2
            bl2 <= bl1;
            br2 <= br1;
            bs2 <= bs1;
        end
    end

    assign btn_left_sync  = bl2;
    assign btn_right_sync = br2;
    assign btn_start_sync = bs2;

endmodule