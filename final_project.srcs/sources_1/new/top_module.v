`timescale 1ns / 1ps
module top_module(
    input clk,         // 100MHz
    input rst,         // BTNC
    input btn_up,      // BTNU
    input btn_down,    // BTND
    input btn_left,    // BTNL
    input btn_right,   // BTNR
    
    // --- ????? USB/PS2 Input --- (don't care for now)
    input ps2_clk,
    input ps2_data,

    output hsync, // VGA hsync
    output vsync, // VGA vsync
    output [3:0] vga_r, 
    output [3:0] vga_g, 
    output [3:0] vga_b,
    
    output [6:0] seg,
    output [3:0] an
);

    wire display_on; // from vga_ctrl
    wire [10:0] h_count; // from vga_ctrl
    wire [9:0]  v_count; // from vga_ctrl

    vga_ctrl VGA(
        .clk(clk),
        .rst(rst),
        .hsync(hsync),
        .vsync(vsync),
        .display_on(display_on),
        .h_count(h_count),
        .v_count(v_count)
    );

    // --- Button Sync ---
    wire btn_up_sync, btn_down_sync, btn_left_sync, btn_right_sync;
    button_sync BTN_SYNC(
        .clk_100mhz(clk),
        .rst(rst),
        .btn_up_in(btn_up), 
        .btn_down_in(btn_down),
        .btn_left_in(btn_left), 
        .btn_right_in(btn_right), 
        .btn_center_in(rst),
        .btn_up_sync(btn_up_sync), 
        .btn_down_sync(btn_down_sync),
        .btn_left_sync(btn_left_sync), 
        .btn_right_sync(btn_right_sync),
        .btn_center_sync()
    );

    // --- Keyboard Decoder --- (don't care for now)
    wire kb_up, kb_down, kb_left, kb_right;
    keyboard_decoder KEYBOARD(
        .clk(clk),
        .rst(rst),
        .ps2_clk(ps2_clk),
        .ps2_data(ps2_data),
        .key_up(kb_up),
        .key_down(kb_down),
        .key_left(kb_left),
        .key_right(kb_right)
    );

    // --- (Button OR Keyboard) ---
    wire final_up    = btn_up_sync    | kb_up; 
    wire final_down  = btn_down_sync  | kb_down;
    wire final_left  = btn_left_sync  | kb_left;
    wire final_right = btn_right_sync | kb_right;

    // --- Game Logic ---
    wire [10:0] player_x;
    wire [9:0]  player_y;
    wire alive;
    wire [31:0] frame_counter;
    wire [31:0] current_scroll;
    wire [13:0] score;

    game_logic GAME(
        .clk(clk),
        .rst(rst),
        .btn_up(final_up),      
        .btn_down(final_down),
        .btn_left(final_left),
        .btn_right(final_right),
        .h_count(h_count),
        .v_count(v_count),
        .player_x(player_x),
        .player_y(player_y),
        .alive(alive),
        .frame_counter(frame_counter),
        .current_scroll(current_scroll),
        .score(score)
    );
    
    seven_seg_ctrl SCORE_DISPLAY(
        .clk(clk),
        .number(score),
        .seg(seg),
        .an(an)
    );

    pixel_renderer RENDER(
        .clk(clk),
        .display_on(display_on),
        .h_count(h_count),
        .v_count(v_count),
        .player_x(player_x),
        .player_y(player_y),
        .alive(alive),
        .frame_counter(frame_counter),
        .current_scroll(current_scroll),
        .r(vga_r),
        .g(vga_g),
        .b(vga_b)
    );

endmodule

// clk : from basys3 100MHz Input Pin -> every module
// rst : from BTNC Input Pin (Reset) -> vga_ctrl, button_sync, keyboard_decoder, game_logic, 7_seg_ctrl
// btn_... : from BTN_U/D/L/R Input Pins -> button_sync -> final_...
// ps2_clk/data : from PS/2 Port Input Pins -> keyboard_decoder -> kb_...
// final_... : from button_sync (btn_..._sync) OR keyboard_decoder (kb_...) -> game_logic

// h_count, v_count : from vga_ctrl H/V Counters -> game_logic, pixel_renderer
// hsync, vsync : from vga_ctrl -> Output Pin (VGA Port)
// display_on : from vga_ctrl -> pixel_renderer (on/off drawing)

// player_x, player_y : from game_logic (player position) -> pixel_renderer
// alive : from game_logic (game state) -> pixel_renderer (Alive/Dead)
// frame_counter : from game_logic -> pixel_renderer
// current_scroll : from game_logic  -> pixel_renderer
// score : from game_logic  -> seven_seg_ctrl

// vga_r/g/b : from pixel_renderer  -> Output Pin (VGA Port)
// seg, an : from seven_seg_ctrl  -> Output Pin (7-Segment Display)