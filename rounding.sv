`timescale 1ns/1ps
module rounding (
  input logic [23:0] mant_in, // 24-bit mantissa (includes leading 1) 
  input logic [9:0] exp_in, // Input exponent 
  input logic guard, // Guard bit 
  input logic sticky, // Sticky bit  
  input logic calc_sign, // Sign of the result 
  input logic [2:0] round, // Rounding mode 
  output logic [24:0] result, // 25-bit mantissa after rounding 
  output logic [9:0] exp_out, // Adjusted exponent after rounding
  output logic inexact // Inexact flag 
);

  //logic [9:0] exp_in; // Input exponent 
  //logic [9:0] exp_out; // Adjusted exponent after rounding
    
  typedef enum logic [2:0] {
    IEEE_NEAR  = 3'b000, // Round to nearest, even 
    IEEE_ZERO  = 3'b001, // Round towards zero 
    IEEE_PINF  = 3'b010, // Round to +Infinity 
    IEEE_NINF  = 3'b011, // Round to -Infinity 
    NEAR_UP    = 3'b100, // Nearest, bias towards +Infinity
    AWAY_ZERO  = 3'b101  // Round away from zero
  } round_mode_t; 

  round_mode_t round_mode; 
  assign round_mode = round_mode_t'(round);// casting

  logic round_increment;
  logic [24:0] mant_rounded;

  assign inexact = (guard | sticky); // Inexact result if either guard or sticky is 1

  always_comb begin
    round_increment = 1'b0; // In case no condition is activated, in other words round_mode does not change
    case (round_mode)
      IEEE_NEAR:  round_increment = inexact & (mant_in[0]);
      IEEE_ZERO:  round_increment = 1'b0;
      IEEE_PINF:  round_increment = inexact & ~calc_sign; // +Infinity rounding
      IEEE_NINF:  round_increment = inexact & calc_sign; // -Infinity rounding
      NEAR_UP:    round_increment = inexact & ((mant_in[0]) | ~calc_sign); // Bias towards +Infinity
      AWAY_ZERO:  round_increment = inexact; // Always round away from zero
      default:    round_increment = inexact & (mant_in[0]); // Default to IEEE nearest-even
    endcase
    mant_rounded = mant_in + round_increment;
  end

  //assign mant_rounded = mant_in + round_increment;

  always_comb begin
    if (mant_rounded[24]) begin // Overflow case
      result = mant_rounded >> 1;
      exp_out = exp_in + 1;
    end else begin
      result = mant_rounded;
      exp_out = exp_in;
    end
  end  

endmodule