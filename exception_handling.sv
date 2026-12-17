`timescale 1ns/1ps
module exception_handling (
  input logic [31:0] a, b, z_calc,
  input logic overflow, underflow, inexact, 
  input logic [2:0] round,
  output logic [31:0] z,
  output logic zero_f, inf_f, nan_f, tiny_f, huge_f, inexact_f  
);
  
  typedef enum logic [2:0] {
  	ZERO = 3'b000,
    INF = 3'b001,
    NORM = 3'b010,
    MIN_NORM = 3'b011,
    MAX_NORM = 3'b100
  } interp_t;

  function interp_t num_interp (input [31:0] z_calc);
    logic [22:0] mant;
    logic [7:0] exp;
    begin
      exp=z_calc[30:23];
      mant=z_calc[22:0];
      if (exp == 8'b00000000) begin
        return ZERO; // Denormal treated as ZERO
      end else if (exp == 8'b11111111) begin
        return INF;  // NaN treated as INF
      end else if (exp == 8'b00000001 && mant == 23'b0) begin
        return MIN_NORM; // Smallest normalized number        NO NEED TO BE INCLUDED
      end else if (exp == 8'b11111110 && mant == 23'h7FFFFF) begin
        return MAX_NORM; // Largest normalized number
      end else begin
        return NORM;
      end
    end
  endfunction  
  
  function logic [30:0] z_num (input interp_t interp);
    begin
      case (interp)
        ZERO: return 31'b0;
        INF: return {8'hFF, 23'b0};
        MIN_NORM: return {8'b1, 23'b0}; // Smallest normalized number (exp = 1, mant = 0)
        MAX_NORM: return {8'hFE, 23'h7FFFFF}; // Largest normalized number (exp = 254, mant = all 1s) //23'h7FFFFF={23{1'b1}}
        default: return 31'b0; // NORM not needed, handled as 0 by default
        endcase
    end    
  endfunction 
  
  interp_t interp_a;
  interp_t interp_b;
  logic sign_z_calc;
  
  always_comb begin
    zero_f =0; // Initialization of status bits
    inf_f= 0;
    nan_f = 0;
    tiny_f = 0; 
    huge_f = 0; 
    inexact_f = 0;
    
    interp_a = num_interp(a);
    interp_b = num_interp(b);
    sign_z_calc = z_calc[31];    
     
    case({interp_a, interp_b}) //Συνδυασμοί a × b εκτός Norm×Norm
      {ZERO, ZERO}, {ZERO, NORM}, {NORM, ZERO}: begin
        zero_f = 1;
        z = {sign_z_calc, z_num(ZERO)};
      end
      {ZERO, INF}, {INF, ZERO}: begin
        nan_f = 1;
        z = {sign_z_calc, z_num(INF)}; // 0 × ∞ = NaN
      end
      {INF, INF}, {INF, NORM}, {NORM, INF}: begin
        inf_f = 1;
        z = {sign_z_calc, z_num(INF)};
      end
      default: begin //Norm × Norm
        if (overflow) begin
          inexact_f = 1'b1;
          case (round)
            3'b001:begin // IEEE_ZERO
              z = {sign_z_calc, z_num(MAX_NORM)};
              huge_f = 1;
            end
            3'b010:begin // IEEE_PINF
              if (sign_z_calc) begin     // αρνητικός αριθμός
                huge_f = 1;
                z = {sign_z_calc, z_num(MAX_NORM)};
              end else begin             // θετικός
                inf_f  = 1;
                z = {sign_z_calc, z_num(INF)};
              end
            end
            3'b011:begin // IEEE_NINF
              if (sign_z_calc) begin     // αρνητικός
                inf_f  = 1;
                z = {sign_z_calc, z_num(INF)};
              end else begin             // θετικός
                huge_f = 1;
                z = {sign_z_calc, z_num(MAX_NORM)};
              end
            end
            3'b000, // IEEE_NEAR
            3'b100, // NEAR_UP
            3'b101:begin // AWAY_ZERO
              z = {sign_z_calc, z_num(INF)};
			  inf_f = 1;
            end
            default: begin
              z = {sign_z_calc, z_num(MAX_NORM)};
              huge_f = 1;
            end
          endcase

        end else if (underflow) begin
          //tiny_f = 1;
          inexact_f = 1'b1;
          case (round)
            3'b001:begin // IEEE_ZERO
              z = {sign_z_calc, z_num(ZERO)};
              zero_f = 1;
            end
            3'b010:begin // IEEE_PINF
              if (sign_z_calc) begin     // αρνητικός → 0
                zero_f = 1;
                z = {sign_z_calc, z_num(ZERO)};
              end else begin             // θετικός → MIN_NORM
                z = {sign_z_calc, z_num(MIN_NORM)};
                tiny_f = 1;
              end
            end
            3'b011:begin // IEEE_NINF
              if (sign_z_calc) begin     // αρνητικός → MIN_NORM
                z = {sign_z_calc, z_num(MIN_NORM)};
                tiny_f = 1;
              end else begin             // θετικός → 0
                zero_f = 1;
                z = {sign_z_calc, z_num(ZERO)};
              end
            end
            3'b000, // IEEE_NEAR
            3'b100, // NEAR_UP
            3'b101: begin // AWAY_ZERO
              z = {sign_z_calc, z_num(MIN_NORM)};
              tiny_f = 1;
            end
            default:begin
              z = {sign_z_calc, z_num(ZERO)};
              zero_f = 1;
            end
          endcase

        end else begin
          // Neither overflow nor underflow
          z = z_calc;
          inexact_f = inexact;
        end
      end
    endcase
    
  end
  
endmodule

