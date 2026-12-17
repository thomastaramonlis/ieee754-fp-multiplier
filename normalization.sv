`timescale 1ns/1ps
module normalization (
  input logic [47:0] P,        // 48-bit product from mantissa multiplication
  input logic [9:0] exp_adj,   // 10-bit exponent input (sum of exponents - bias)
  output logic [22:0] mant_norm, // 23-bit normalized mantissa
  output logic [9:0] exp_norm,  // 10-bit normalized exponent
  output logic guard,          // Guard bit
  output logic sticky          // Sticky bit
);

  assign mant_norm = P[47] ? P[46:24] : P[45:23]; // Shift logic
  assign exp_norm = P[47] ? exp_adj + 1 : exp_adj; // Adjust exponent if shifted
  assign guard  = P[47] ? P[23] : P[22]; // Guard bit assignment
  assign sticky = P[47] ? |P[22:0] : |P[21:0]; // Sticky bit assignment

endmodule

