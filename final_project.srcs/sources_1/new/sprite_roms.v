`timescale 1ns / 1ps

// --- GIF ROM (Black & White) ---
module gif_bw_rom ( 
    input clk,
    input [18:0] addr, 
    output reg data_out // bw
);
    (* rom_style = "block" *) reg rom [0:460799];
    initial $readmemb("rickroll_bw.mem", rom); 
    always @(posedge clk) data_out <= rom[addr];
endmodule

// --- Chicken Sprite (KEEP) ---
module chicken_rom (
    input clk,
    input [9:0] addr,
    output reg [11:0] rgb_out // 12-bit RGB
);
    reg [11:0] rom [0:899];
    initial $readmemh("Chic_Jang_f0f.mem", rom);
    always @(posedge clk) rgb_out <= rom[addr];
endmodule

module gameover_rom (
    input clk,
    input [13:0] addr, // 2^14 = 16384 > 10143
    output reg data_out // bw
);

    (* rom_style = "block" *) reg rom [0:10142]; 
    
    initial begin
        $readmemb("GameOver_bw.mem", rom);
    end
    
    always @(posedge clk) data_out <= rom[addr];
endmodule
