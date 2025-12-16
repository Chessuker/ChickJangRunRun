// Copyright 1986-2015 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2015.4 (win64) Build 1412921 Wed Nov 18 09:43:45 MST 2015
// Date        : Wed Dec 10 17:08:56 2025
// Host        : LAPTOP-QOCHRTAO running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode synth_stub
//               c:/OpalFolder/KMUTT/vivado/final_project/final_project.srcs/sources_1/ip/rom_purple_car/rom_purple_car_stub.v
// Design      : rom_purple_car
// Purpose     : Stub declaration of top-level module interface
// Device      : xc7a35tcpg236-1
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
(* x_core_info = "blk_mem_gen_v8_3_1,Vivado 2015.4" *)
module rom_purple_car(clka, addra, douta)
/* synthesis syn_black_box black_box_pad_pin="clka,addra[10:0],douta[11:0]" */;
  input clka;
  input [10:0]addra;
  output [11:0]douta;
endmodule
