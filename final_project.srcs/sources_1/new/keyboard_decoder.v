`timescale 1ns / 1ps
module keyboard_decoder(
    input clk,
    input rst,
    input ps2_clk,
    input ps2_data,
    output reg key_up,
    output reg key_down,
    output reg key_left,
    output reg key_right
);

    wire [7:0] rx_data;
    wire rx_done;
    
    ps2_rx ps2_unit (
        .clk(clk), .rst(rst),
        .ps2_clk(ps2_clk), .ps2_data(ps2_data),
        .rx_data(rx_data), .rx_done_tick(rx_done)
    );

    reg key_rel; // Flag to indicate key release (F0 code)
    reg extended; // Flag for extended keys (E0 code like arrows)

    always @(posedge clk) begin
        if (rst) begin
            key_up <= 0; key_down <= 0; key_left <= 0; key_right <= 0;
            key_rel <= 0; extended <= 0;
        end else if (rx_done) begin
            if (rx_data == 8'hF0) begin
                key_rel <= 1; // Next code is a release
            end else if (rx_data == 8'hE0) begin
                extended <= 1; // Next code is extended
            end else begin
                // Processing actual key codes
                
                // Logic: ??? key_rel=1 ??????????????? (??? reset ??????? 0)
                // ??? key_rel=0 ???????????? (??? set ??????? 1)
                
                case (rx_data)
                    8'h1D: key_up    <= ~key_rel; // W
                    8'h1B: key_down  <= ~key_rel; // S
                    8'h1C: key_left  <= ~key_rel; // A
                    8'h23: key_right <= ~key_rel; // D
                    
                    // Arrow Keys (????????? E0)
                    8'h75: if (extended) key_up    <= ~key_rel; // Up Arrow
                    8'h72: if (extended) key_down  <= ~key_rel; // Down Arrow
                    8'h6B: if (extended) key_left  <= ~key_rel; // Left Arrow
                    8'h74: if (extended) key_right <= ~key_rel; // Right Arrow
                endcase
                
                // Reset flags after processing a valid key
                key_rel <= 0;
                extended <= 0;
            end
        end
    end
endmodule