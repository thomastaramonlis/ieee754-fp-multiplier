`include "normalization.sv"
`include "rounding.sv"
`include "exception_handling.sv"
`timescale 1ns/1ps
module main (  
  input logic clk,
  input logic rst_n,
  input logic [31:0] a, b,
  input logic [2:0] rnd,
  output logic [31:0] z,
  output logic [7:0] status
);

  // Intermediate signals
  logic sign;
  logic [9:0] exp_sum, exp_adj, exp_norm, exp_rounded; //, exp_post_round
  logic [47:0] mantissa_product;
  logic [22:0] mantissa_norm;//, mantissa_post_round
  logic guard, sticky;
  logic [24:0] mantissa_rounded;
  logic overflow, underflow, inexact;
  logic zero_flag, inf_flag, nan_flag, tiny_flag,huge_flag, inexact_flag;

  // 1) Sign calculation
  assign sign = a[31] ^ b[31];

  // 2) Exponent addition
  assign exp_sum = a[30:23] + b[30:23];

  // 3) Subtract bias
  assign exp_adj = exp_sum - 127;

  // 4) Mantissa multiplication (including leading ones)
  assign mantissa_product = {1'b1, a[22:0]} * {1'b1, b[22:0]};

  // 5) Normalization
  normalization norm_module (
    .P(mantissa_product),
    .exp_adj(exp_adj),
    .mant_norm(mantissa_norm),
    .exp_norm(exp_norm),
    .guard(guard),
    .sticky(sticky)
  );

  // 6) Pipeline stage (registering values)
  logic [9:0] exp_pipe;
  logic [22:0] mantissa_pipe;
  logic guard_pipe, sticky_pipe, sign_pipe;
  logic [31:0] a_pipe, b_pipe;
  logic [2:0] rnd_pipe;

  always_ff @(posedge clk) begin // or negedge rst_n
    if (!rst_n) begin
      exp_pipe <= 0;
      mantissa_pipe <= 0;
      guard_pipe <= 0;
      sticky_pipe <= 0;
      a_pipe <= 0;
      b_pipe <= 0;
      rnd_pipe <= 0;
      sign_pipe <= 0;
    end else begin
      exp_pipe <= exp_norm;
      mantissa_pipe <= mantissa_norm;
      guard_pipe <= guard;
      sticky_pipe <= sticky;
      a_pipe <= a;
      b_pipe <= b;
      rnd_pipe <= rnd;
      sign_pipe <= sign;
    end
  end

  // 7) Rounding module
  rounding round_module (
    .mant_in({1'b1, mantissa_pipe}),
    .exp_in(exp_pipe),//aallagi
    .guard(guard_pipe),
    .sticky(sticky_pipe),
    .calc_sign(sign_pipe),
    .round(rnd_pipe),
    .result(mantissa_rounded),
    .exp_out(exp_rounded),	//allagi
    .inexact(inexact)
  );

  logic [31:0] z_calc;
  assign z_calc = {sign, exp_rounded[7:0], mantissa_rounded[22:0]};
  
  always_comb begin   
    overflow = (exp_rounded[7:0] >= 255); //chat evale μαχ 255 θέλειι 254   
    underflow = (exp_pipe <= 0); //exp_pipe is exp_norm
    //overflow  = (exp_rounded[8] || exp_rounded[7:0] == 8'hFF); // >=255
    //underflow = (exp_pipe[7:0] == 8'h00);
  end

  
  // 8) Exception handling
  exception_handling exception_module (
    .a(a_pipe),
    .b(b_pipe),
    .z_calc(z_calc),
    .overflow(overflow),
    .underflow(underflow),
    .inexact(inexact),
    .round(rnd_pipe),
    .z(z),
    .zero_f(zero_flag), 
    .inf_f(inf_flag), 
    .nan_f(nan_flag), 
    .tiny_f(tiny_flag), 
    .huge_f(huge_flag), 
    .inexact_f(inexact_flag)
  );
  
  assign status = {1'b0 , 1'b0, inexact_flag, huge_flag, tiny_flag, nan_flag, inf_flag, zero_flag};
  
endmodule
