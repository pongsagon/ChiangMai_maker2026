/*
 * Copyright (c) 2024 Uri Shaked
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_vga_example(
  input  wire [7:0] ui_in,    // Dedicated inputs
  output wire [7:0] uo_out,   // Dedicated outputs
  input  wire [7:0] uio_in,   // IOs: Input path
  output wire [7:0] uio_out,  // IOs: Output path
  output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
  input  wire       ena,      // always 1 when the design is powered, so you can ignore it
  input  wire       clk,      // clock
  input  wire       rst_n     // reset_n - low to reset
);

  // VGA signals
  wire hsync;
  wire vsync;
  wire [1:0] R;
  wire [1:0] G;
  wire [1:0] B;
  wire video_active;
  wire [9:0] pix_x;
  wire [9:0] pix_y;

  // TinyVGA PMOD
  assign uo_out = {hsync, B[0], G[0], R[0], vsync, B[1], G[1], R[1]};

  // Unused outputs assigned to 0.
  assign uio_out = 0;
  assign uio_oe  = 0;

  // Suppress unused signals warning
  wire _unused_ok = &{ena, ui_in, uio_in};

  reg [9:0] counter;

  hvsync_generator hvsync_gen(
    .clk(clk),
    .reset(~rst_n),
    .hsync(hsync),
    .vsync(vsync),
    .display_on(video_active),
    .hpos(pix_x),
    .vpos(pix_y)
  );
  
  reg [9:0] left;
  reg [9:0] top;
  reg [8:0] top2;
  reg [9:0] size;
  reg [5:0] color;

    wire object_1 = (pix_x > left) & (pix_x < left+size) & (pix_y > top) & (pix_y < top+size);
  //wire object_2 = (pix_x > 50) & (pix_x < 100) & (pix_y > top2) & (pix_y < top2+50);
  wire object_2 = ((pix_x - 100)*(pix_x-100) + (pix_y - top2)*(pix_y - top2)) < 2000;
  wire hit = object_1 & object_2;

  always @(*) begin
    if (hit) color = 6'b110000;
		else if (object_1) color = 6'b001100;
    else if (object_2) color = 6'b000011;
		else color = 6'b000000;
  end

  reg [17:0] prescaler;	// to slow down input
  // game state
	parameter NEW_GAME=2'b00, PLAY=2'b01;
	reg [1:0] state;
  always @(posedge clk) begin
    if (~rst_n) begin
      state <= NEW_GAME;
    end else begin
        case (state)
          NEW_GAME: begin
              left <= 120;
              top <= 240;
              top2 <= 0;
              size <= 100;
              state <= PLAY;
          end
          PLAY: begin
              prescaler <= prescaler + 1;
              if (prescaler == 0) begin
                  top2 <= top2 + 1;
                  if (ui_in[0]) begin		// will loop back to 0, wrap left/right
                    left <= left - 1;
                  end
                  if (ui_in[1]) begin
                    left <= left + 1;
                  end
              end
              if (hit) state <= NEW_GAME;
          end
        endcase
    end
  end

  assign R = (video_active) ? color[5:4]:0;
  assign G = (video_active) ? color[3:2]:0;
  assign B = (video_active) ? color[1:0]:0;

endmodule


