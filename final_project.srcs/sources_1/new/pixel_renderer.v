`timescale 1ns / 1ps

module pixel_renderer(
    input clk, 
    input display_on, // from vga_ctrl
    input [10:0] h_count, input [9:0] v_count, // from vga_ctrl
    input [10:0] player_x, input [9:0] player_y, // from game_logic
    input alive, // from game_logic
    input [31:0] frame_counter, // from game_logic
    input [31:0] current_scroll, // from game_logic
    output reg [3:0] r, g, b // to vga_ctrl
);

    // ==============
    // 1. PARAMETERS
    // ==============
    parameter LANE_HEIGHT = 60;
    parameter CAR_WIDTH   = 60;
    parameter CAR_HEIGHT  = 30;
    parameter LOG_WIDTH   = 120;
    parameter PLAYER_SIZE = 30; 
    parameter SCREEN_W    = 1366;
    parameter SCREEN_H    = 768;

    // --- GIF Rickroll (B/W) ---
    parameter GIF_W = 160;      
    parameter GIF_H = 160;      
    parameter GIF_FRAMES = 18;  
    parameter GIF_SCALE = 2;    
    parameter GIF_X_START = (SCREEN_W - (GIF_W * GIF_SCALE)) / 2;
    parameter GIF_Y_START = (SCREEN_H - (GIF_H * GIF_SCALE)) / 2;

    // --- Game Over Text ---
    parameter GO_W = 147;
    parameter GO_H = 23;
    parameter GO_FRAMES = 3;
    parameter GO_SCALE = 4; 
    
    // Game Over Text Position
    parameter GO_X_START = (SCREEN_W - (GO_W * GO_SCALE)) / 2; // Centered
    parameter GO_Y_START = GIF_Y_START - (GO_H * GO_SCALE) - 20; // Above GIF by 20 pixels

    // ==============================
    // 2. WORLD & BIOME CALCULATIONS 
    // ==============================
    wire [31:0] pixel_world_y = (SCREEN_H - v_count) + current_scroll; // Convert screen Y to world Y. use 32 bits to avoid overflow
    wire [31:0] lane_idx = pixel_world_y / LANE_HEIGHT; // Which lane the pixel is in. use 32 bits to avoid overflow
    wire [5:0]  lane_offset_y = pixel_world_y % LANE_HEIGHT; // Y offset within the lane. use 6 bits (0-59)
    
    wire is_safe_zone = (lane_idx <= 2); // First 3 lanes are safe zones

     // Pseudo-Random Generation for Biome
    wire [31:0] lane_hash = (lane_idx * 57) ^ (lane_idx * 13) ^ (lane_idx >> 4); // same hash function as in game_logic.v
    wire [6:0]  random_100 = lane_hash % 100; // 0-99
    
    // 0 - 24 : River (25%)
    // 25 - 79: Road  (55%)
    // 80 - 99: Grass (20%)
    wire is_river = !is_safe_zone && (random_100 < 25);
    wire is_road  = !is_safe_zone && (random_100 >= 25 && random_100 < 80);
    wire lane_dir = (lane_hash[2] == 1); // L->R if 1, R->L if 0
    
    wire [5:0] road_speed = (lane_idx % 3) + 4; // 4,5,6
    wire [5:0] river_speed = 2; 
    wire [5:0] current_speed = is_river ? river_speed : road_speed; 
    wire [10:0] obj_spacing = 250 + ((lane_idx * 37) % 300); // 250-549 pixels
    wire [31:0] traffic_flow = frame_counter * current_speed; 

    // ========================
    // 3. ADDRESS CALCULATION
    // ========================
    wire [10:0] h_lookahead = h_count + 1; // Lookahead. use to avoid blanking issues

    // --- Traffic Position ---
    reg [11:0] obj_rel_x_curr; // relative X position of object in current lane
    always @(*) begin
        if (lane_dir == 0) obj_rel_x_curr = (h_count + 10000 - traffic_flow) % obj_spacing;
        else obj_rel_x_curr = (h_count + traffic_flow) % obj_spacing;
    end

    // --- Chicken Sprite Address ---
    wire [10:0] chick_col = h_lookahead - player_x; 
    wire [9:0]  chick_row = v_count - player_y; 
    wire [9:0]  chick_addr = (chick_row * PLAYER_SIZE) + chick_col;
    
    // --- Rickroll GIF Address ---
    wire [4:0]  gif_frame_idx = (frame_counter / 8) % GIF_FRAMES;
    wire [10:0] gif_local_x = (h_lookahead - GIF_X_START) / GIF_SCALE;
    wire [10:0] gif_local_y = (v_count - GIF_Y_START) / GIF_SCALE;
    wire [18:0] gif_addr = (gif_frame_idx * GIF_W * GIF_H) + (gif_local_y * GIF_W) + gif_local_x;

    // --- Game Over Text Address ---
    // 3 frames, change every 16 frames
    wire [1:0]  go_frame_idx = (frame_counter / 16) % GO_FRAMES; 
    wire [10:0] go_local_x = (h_lookahead - GO_X_START) / GO_SCALE;
    wire [10:0] go_local_y = (v_count - GO_Y_START) / GO_SCALE;
    
    // Address Formula: (Frame * W * H) + (Y * W) + X
    wire [13:0] go_addr = (go_frame_idx * GO_W * GO_H) + (go_local_y * GO_W) + go_local_x;

    // ======================
    // 4. ROM INSTANTIATION
    // ======================
    wire [11:0] rgb_chicken; // 12-bit RGB from chicken ROM
    wire gif_pixel_bit; 
    wire go_pixel_bit; 

    // Instantiate Chicken ROM
    chicken_rom CHICK_ROM_INST (
        .clk(clk), .addr(chick_addr), .rgb_out(rgb_chicken)
    );
    
    // Instantiate GIF ROM
    gif_bw_rom GIF_ROM_INST (
        .clk(clk), .addr(gif_addr), .data_out(gif_pixel_bit)
    );
    
    // Instantiate Game Over ROM
    gameover_rom GO_ROM_INST (
        .clk(clk),
        .addr(go_addr),
        .data_out(go_pixel_bit)
    );

    // ==========================================
    // 5. DRAW FLAGS & BOXES
    // ==========================================
    // draw flags to indicate whether to draw certain objects
    wire draw_car_box = is_road && (obj_rel_x_curr < CAR_WIDTH) &&
                        (lane_offset_y >= (LANE_HEIGHT - CAR_HEIGHT)/2) && 
                        (lane_offset_y < (LANE_HEIGHT + CAR_HEIGHT)/2);
                        
    wire draw_log_box = is_river && (obj_rel_x_curr < LOG_WIDTH) &&
                        (lane_offset_y >= (LANE_HEIGHT - CAR_HEIGHT)/2) && 
                        (lane_offset_y < (LANE_HEIGHT + CAR_HEIGHT)/2);
                        
    wire draw_player_box = (h_count >= player_x) && (h_count < player_x + PLAYER_SIZE) &&
                           (v_count >= player_y) && (v_count < player_y + PLAYER_SIZE);

    wire draw_gif_box = (h_count >= GIF_X_START) && (h_count < GIF_X_START + (GIF_W * GIF_SCALE)) &&
                        (v_count >= GIF_Y_START) && (v_count < GIF_Y_START + (GIF_H * GIF_SCALE));
                        
    wire draw_go_box = (h_count >= GO_X_START) && (h_count < GO_X_START + (GO_W * GO_SCALE)) &&
                       (v_count >= GO_Y_START) && (v_count < GO_Y_START + (GO_H * GO_SCALE));

    // ==========================================
    // 6. FINAL COLOR MIXER
    // ==========================================
    always @(*) begin
        // if display is off, output black
        if (!display_on) begin
            r = 0; g = 0; b = 0;
        end 

        else if (!alive) begin
            // --- DEAD STATE ---
            
            // Layer 1 (Top): Game Over Text
            if (draw_go_box && go_pixel_bit == 0) begin
                r = 4'hF; g = 4'hF; b = 4'hF; // White text
            end
            // Layer 2: Rickroll GIF
            else if (draw_gif_box) begin
                if (gif_pixel_bit) begin r = 4'hF; g = 4'hF; b = 4'hF; end // White pixel
                else begin r = 4'h0; g = 4'h0; b = 4'h0; end // Black pixel
            end 
            // Layer 3 (Bottom): Background
            else begin
                r = 4'h4; g = 4'h0; b = 4'h0; // Dark Red Background
            end
        end 
        else begin
            // --- ALIVE STATE (Gameplay) ---
            // Priority: Player > Car > Log > Biome Background
            
            if (draw_player_box && rgb_chicken != 12'h000) begin 
                r = rgb_chicken[11:8]; g = rgb_chicken[7:4]; b = rgb_chicken[3:0]; // color from Chicken sprite
            end 
            else if (draw_car_box) begin
                if (lane_dir == 0) begin r = 4'h0; g = 4'h0; b = 4'hF; end // Blue car L->R
                else begin r = 4'hF; g = 4'h0; b = 4'hF; end // Magenta car R->L
                if (lane_offset_y > 40) begin r = r >> 1; g = g >> 1; b = b >> 1; end // Darken bottom half for shading
            end 
            else if (draw_log_box) begin
                r = 4'h8; g = 4'h4; b = 4'h0; // Brown log
                if (obj_rel_x_curr % 10 == 0) begin r = 4'h6; g = 4'h3; b = 4'h0; end // Add texture
            end 
            else if (is_river) begin
                r = 4'h0; g = 4'h0; b = 4'hD; // Blue river
                if ((h_count + traffic_flow/2) % 40 < 5) b = 4'hF; // Add water highlights
            end
            else if (is_road) begin 
                r = 4'h4; g = 4'h4; b = 4'h4; // Gray road 
                if (lane_offset_y > 28 && lane_offset_y < 32 && h_count[5]) 
                    begin r = 4'hF; g = 4'hF; b = 4'hF; end // Yellow lane divider
            end 
            else begin // Grass
                r = 4'h2; g = 4'hA; b = 4'h2; 
                if (lane_offset_y == 0) begin r=0; g=6; b=0; end // Darker line between safe zones
            end
        end
    end

endmodule