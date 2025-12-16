`timescale 1ns / 1ps
module game_logic(
    input clk,
    input rst, // BTNC
    input btn_up, input btn_down, input btn_left, input btn_right,

    // h_count: 0-1365 (11 bit = 2048), v_count: 0-767 (10 bit = 1024)
    input [10:0] h_count, input [9:0]  v_count, // from vga_ctrl

    // player position on screen
    output reg [10:0] player_x, 
    output reg [9:0]  player_y,

    // 1=alive, 0=dead
    output reg alive, // to pixel_renderer
    output reg [31:0] frame_counter, // to pixel_renderer
    output reg [31:0] current_scroll, // to pixel_renderer
    output reg [13:0] score // to 7_seg
);

    // --- Parameters ---
    parameter LANE_HEIGHT = 60;
    parameter PLAYER_SIZE = 30;
    parameter CAR_WIDTH   = 60;
    parameter LOG_WIDTH   = 120;
    parameter SCREEN_W    = 1366;
    parameter SCREEN_H    = 768;
    parameter MOVE_STEP_X = 60;
    parameter [31:0] START_WORLD_Y = (2 * LANE_HEIGHT) + (LANE_HEIGHT / 2) - (PLAYER_SIZE / 2); // start at safe zone at lane 2

    // --- State & Variables ---
    reg [1:0] state; // 0=IDLE, 1=PLAY, 2=DEAD
    reg [31:0] player_world_y;
    reg [31:0] target_scroll;
    reg [10:0] player_screen_x; // use reg 11 bit but beware of underflow because we do subtraction.
    reg [31:0] max_world_y; // highest y reached for score calculation

    reg last_up, last_down, last_left, last_right; // for edge detection
    wire frame_tick = (h_count == 0 && v_count == 0); // 1 frame per tick. tick every 16.67ms at 60Hz

    // --- PROCEDURAL GENERATION (Biome Logic) ---
    wire [31:0] player_center_y = player_world_y + (PLAYER_SIZE / 2); 
    wire [31:0] current_lane_idx = player_center_y / LANE_HEIGHT; // which lane the player is currently in

    // 1. Safe Zone (3 first lanes)
    wire is_safe_zone = (current_lane_idx <= 2);

    // 2. Random Generator (Deterministic Hash)
    // formula ((idx * prime1) ^ (idx >> constant)) % 100
    wire [31:0] noise_val = (current_lane_idx * 57) ^ (current_lane_idx * 13) ^ (current_lane_idx >> 4);
    wire [6:0]  random_100 = noise_val % 100; // 0-99

    // 3. Define Terrain Types
    // 0 - 24 : River (25%)
    // 25 - 79: Road  (55%)
    // 80 - 99: Grass (20%)
    wire is_river = !is_safe_zone && (random_100 < 25);
    wire is_road  = !is_safe_zone && (random_100 >= 25 && random_100 < 80);
    // the rest is grass

    // 4. Direction & Speed
    wire lane_dir = (noise_val[2] == 1); // L->R if 1, R->L if 0

    // speed
    wire [5:0] road_speed  = (current_lane_idx % 3) + 4; // random 4,5,6
    wire [5:0] river_speed = 2;
    wire [5:0] current_speed = is_river ? river_speed : road_speed;
    
    // ระยะห่าง (Spacing)
    wire [10:0] obj_spacing = 250 + ((current_lane_idx * 37) % 300); // 250-549 pixels

    // --- Object Position Calculation ---
    wire [31:0] traffic_flow = frame_counter * current_speed;
    reg [11:0] relative_pos; // use to calculate object position relative to player
    
    // calculate relative position based on lane direction. use
    always @(*) begin
        if (lane_dir == 0) // L->R
            relative_pos = (player_screen_x + 10000 - traffic_flow) % obj_spacing; // add large number to avoid negative modulo
        else // R->L
            relative_pos = (player_screen_x + traffic_flow) % obj_spacing; 
    end

    // --- Hit/Safe Checks ---
    // Hit Car
    wire hit_car = is_road && (relative_pos < CAR_WIDTH);
    
    // On Log
    wire on_log  = is_river && (relative_pos < LOG_WIDTH);

    // --- Main Logic ---
    always @(posedge clk) begin
        if (rst) begin
            state <= 0;
            player_world_y <= START_WORLD_Y;
            max_world_y <= START_WORLD_Y;
            player_screen_x <= SCREEN_W / 2;
            current_scroll <= 0; 
            target_scroll <= 0;
            frame_counter <= 0; 
            alive <= 1; 
            score <= 0;
        end else if (frame_tick) begin 
            frame_counter <= frame_counter + 1;
            
            // Update Score
            if (player_world_y > max_world_y) max_world_y <= player_world_y;
            if (max_world_y > START_WORLD_Y) score <= (max_world_y - START_WORLD_Y) / LANE_HEIGHT; // + score per lane crossed
            if (score > 9999) score <= 9999; // cap score to 9999

            // State Machine. There are 3 states: IDLE, PLAYING, DEAD
            case (state)
                0: if (btn_up || btn_down || btn_left || btn_right) begin 
                    state <= 1; alive <= 1; 
                end
                
                1: begin // PLAYING
                    // 1. FLOATING LOGIC (move along with river)
                    if (is_river && on_log) begin
                        if (lane_dir == 0) begin // L->R
                             player_screen_x <= player_screen_x + river_speed; 
                        end else begin // R->L
                             // check underflow
                             if (player_screen_x >= river_speed)
                                player_screen_x <= player_screen_x - river_speed;
                             else
                                player_screen_x <= 0;
                        end
                    end

                    // 2. PLAYER INPUT MOVEMENT
                    if (btn_up && !last_up) begin
                        player_world_y <= player_world_y + LANE_HEIGHT; // move up
                        if (player_world_y + LANE_HEIGHT > START_WORLD_Y) begin // adjust target scroll
                            if ((player_world_y + LANE_HEIGHT - START_WORLD_Y) > target_scroll)
                                target_scroll <= player_world_y + LANE_HEIGHT - START_WORLD_Y;
                        end
                    end
                    if (btn_down && !last_down) begin // move down
                        if (player_world_y > current_scroll + LANE_HEIGHT) // prevent moving below screen
                           player_world_y <= player_world_y - LANE_HEIGHT;
                    end
                    if (btn_left && !last_left) begin // move left
                        if (player_screen_x > MOVE_STEP_X) player_screen_x <= player_screen_x - MOVE_STEP_X;
                    end
                    if (btn_right && !last_right) begin // move right
                        if (player_screen_x < SCREEN_W - MOVE_STEP_X) player_screen_x <= player_screen_x + MOVE_STEP_X;
                    end

                    // 3. CAMERA FOLLOW
                    if (current_scroll < target_scroll) begin
                        if (target_scroll - current_scroll > 100) current_scroll <= current_scroll + 6; 
                        else current_scroll <= current_scroll + 3;
                    end
                    
                    // 4. DEATH CONDITIONS
                    // die 1: Hit Car
                    if (hit_car) begin state <= 2; alive <= 0; end
                    
                    // die 2: Drown
                    if (is_river && !on_log) begin state <= 2; alive <= 0; end
                    
                    // die 3: Out of horizontal bounds
                    if (player_screen_x <= 0 || player_screen_x >= SCREEN_W - 30) begin state <= 2; alive <= 0; end

                    // die 4: หลุดขอบจอล่าง (not necessary but for safety)
                    if (player_world_y < current_scroll) begin state <= 2; alive <= 0; end
                end

                2: begin // DEAD (same as IDLE but wait for UP to restart)
                    if (btn_up && !last_up) begin
                        state <= 0; alive <= 1;
                        player_world_y <= START_WORLD_Y;
                        max_world_y <= START_WORLD_Y;
                        player_screen_x <= SCREEN_W / 2;
                        current_scroll <= 0; 
                        target_scroll <= 0;
                        max_world_y <= START_WORLD_Y;
                    end
                end
            endcase
            
            // Update Last Button States
            last_up <= btn_up; last_down <= btn_down; last_left <= btn_left; last_right <= btn_right;
        end
    end

    // --- Output Player Position on Screen ---
    // use always comb to update it immediately
    always @(*) begin
        player_y = (SCREEN_H + current_scroll) - player_world_y - PLAYER_SIZE;
        player_x = player_screen_x;
    end
endmodule