`timescale 1ns / 1ps

module button_sync(
    input clk_100mhz, // from basys3 clock
    input rst, // from BTNC
    input btn_up_in,
    input btn_down_in,
    input btn_left_in,
    input btn_right_in,
    input btn_center_in,
    output btn_up_sync,
    output btn_down_sync,
    output btn_left_sync,
    output btn_right_sync,
    output btn_center_sync
);

    // Double flip-flop synchronizers for each button
    reg bu1, bu2, bd1, bd2, bl1, bl2, br1, br2, bc1, bc2;

    always @(posedge clk_100mhz) begin
        if (rst) begin // Asynchronous reset
            bu1 <= 0; bu2 <= 0; bd1 <= 0; bd2 <= 0;
            bl1 <= 0; bl2 <= 0; br1 <= 0; br2 <= 0;
            bc1 <= 0; bc2 <= 0;
        end else begin
            bu1 <= btn_up_in; bu2 <= bu1;
            bd1 <= btn_down_in; bd2 <= bd1;
            bl1 <= btn_left_in; bl2 <= bl1;
            br1 <= btn_right_in; br2 <= br1;
            bc1 <= btn_center_in; bc2 <= bc1;
        end
    end

    assign btn_up_sync = bu2;
    assign btn_down_sync = bd2;
    assign btn_left_sync = bl2;
    assign btn_right_sync = br2;
    assign btn_center_sync = bc2;

endmodule

// use to synchronize button inputs to the clk_100mhz clock domain