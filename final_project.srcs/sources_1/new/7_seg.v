`timescale 1ns / 1ps
module seven_seg_ctrl(
    input clk,          // 100MHz 
    input [13:0] number, // 0-9999 
    output reg [6:0] seg, // a,b,c,d,e,f,g  
    output reg [3:0] an   // Anodes 0-3
);

    // 1. Digit Extraction (Devide number into thousands, hundreds, tens, units)
    wire [3:0] th, hun, ten, unit;
    assign th   = (number / 1000) % 10;
    assign hun  = (number / 100) % 10;
    assign ten  = (number / 10) % 10;
    assign unit = number % 10;

    // 2. Multiplexing Clock (Refresh Rate)
    reg [16:0] refresh_counter;
    wire [1:0] digit_select = refresh_counter[16:15];  // 2 MSBs for 4 digits

    // 100MHz / 2^17 = ~762Hz refresh rate

    always @(posedge clk) begin
        refresh_counter <= refresh_counter + 1;
    end

    // 3. Digit Select & Anode Control
    reg [3:0] current_digit;
    
    always @(*) begin

        // 00 -> unit
        // 01 -> ten
        // 10 -> hun
        // 11 -> th
        
        case (digit_select)
            2'b00: begin
                an = 4'b1110; // Active Low
                current_digit = unit;
            end
            2'b01: begin
                an = 4'b1101; 
                current_digit = ten;
            end
            2'b10: begin
                an = 4'b1011;  
                current_digit = hun;
            end
            2'b11: begin
                an = 4'b0111; 
                current_digit = th;
            end
        endcase
    end

    // 4. Hex/BCD to 7-Segment Decoding (Cathode Control)
    always @(*) begin
        case (current_digit)
            4'h0: seg = 7'b1000000; // 0
            4'h1: seg = 7'b1111001; // 1
            4'h2: seg = 7'b0100100; // 2
            4'h3: seg = 7'b0110000; // 3
            4'h4: seg = 7'b0011001; // 4
            4'h5: seg = 7'b0010010; // 5
            4'h6: seg = 7'b0000010; // 6
            4'h7: seg = 7'b1111000; // 7
            4'h8: seg = 7'b0000000; // 8
            4'h9: seg = 7'b0010000; // 9
            default: seg = 7'b1111111; // Off
        endcase
    end

endmodule