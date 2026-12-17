`timescale 1ns/1ps
`include "multiplication.sv"

module test_status_z_combinations
  ( input  logic         clk,
    input  logic         valid,
    input  logic [7:0]   status,
    input  logic [31:0]  a, b, z );

   logic zero_f = status[0];
   logic inf_f  = status[1];
   logic nan_f  = status[2];
   logic tiny_f = status[3];
   logic huge_f = status[4];

   logic [7:0] a_exp , b_exp , z_exp;
   logic [22:0] z_man;

   assign a_exp = a[30:23];
   assign b_exp = b[30:23];
   assign z_exp = z[30:23];
   assign z_man = z[22:0];

   property P_ZERO_OK;
      @(posedge clk) valid && zero_f |-> (z_exp == 8'h00);
   endproperty
   assert property (P_ZERO_OK)
     else $error("ZERO flag but z_exp != 0");

   property P_INF_OK;
      @(posedge clk) valid && inf_f  |-> (z_exp == 8'hFF);
   endproperty
   assert property (P_INF_OK)
     else $error("INF flag but z_exp != 255");

   property P_NAN_PRECOND;
      @(posedge clk)
      valid && nan_f |-> (
         ($past(a_exp,3)==8'h00 && $past(b_exp,3)==8'hFF) ||
         ($past(a_exp,3)==8'hFF && $past(b_exp,3)==8'h00)
      );
   endproperty
   assert property (P_NAN_PRECOND)
     else $error("NAN flag without pattern 0×Inf 3 cycles before");

   property P_HUGE_OK;
      @(posedge clk)
      valid && huge_f |-> (
         (z_exp == 8'hFF) ||
         (z_exp == 8'hFE && z_man == 23'h7FFFFF)
      );
   endproperty
   assert property (P_HUGE_OK)
     else $error("HUGE flag but z is not Inf neither MaxNorm");

   property P_TINY_OK;
      @(posedge clk)
      valid && tiny_f |-> (
         (z_exp == 8'h00) ||
         (z_exp == 8'h01 && z_man == 23'h000000)
      );
   endproperty
   assert property (P_TINY_OK)
     else $error("TINY flag but z is not Zero neither MinNorm");

endmodule


module test_status_bits (
  input logic [7:0] status,
  input logic       valid
);

  logic zero_f   = status[0];
  logic inf_f    = status[1];
  logic nan_f    = status[2];
  logic tiny_f   = status[3];
  logic huge_f   = status[4];

  always_comb begin
    if (valid) begin
      assert (!(zero_f && inf_f))
        else $error("ZERO and INF flags asserted simultanuesly");

      assert (!(zero_f && nan_f))
        else $error("ZERO and NAN flags asserted simultaneously");

      assert (!(zero_f && tiny_f))
        else $error("ZERO and TINY flags asserted simultaneously");

      assert (!(zero_f && huge_f))
        else $error("ZERO and HUGE flags asserted simultaneously");

      assert (!(inf_f && nan_f))
        else $error("INF and NAN flags asserted simultaneously");

      assert (!(inf_f && tiny_f))
        else $error("INF and TINY flags asserted simultaneously");

      assert (!(inf_f && huge_f))
        else $error("INF and HUGE flags asserted simultaneously");

      assert (!(nan_f && tiny_f))
        else $error("NAN and TINY flags asserted simultaneously");

      assert (!(nan_f && huge_f))
        else $error("NAN and HUGE flags asserted simultaneously");

      assert (!(tiny_f && huge_f))
        else $error("TINY and HUGE flags asserted simultaneously");
    end
  end

endmodule

     
module tb_fp_mult_top;

  // Clock and reset
  logic clk;
  logic rst_n;

  // DUT interface
  logic [31:0] a, b;
  logic [31:0] z;
  logic [7:0] status;
  logic [2:0] round;

  // Instantiate DUT
  fp_mult_top dut (
    .clk(clk),
    .rst(rst_n),
    .a(a),
    .b(b),
    .rnd(round),
    .z(z),
    .status(status)
  );
  // Bind τα assertion modules
  bind fp_mult_top test_status_bits           u_status_bits   (.status(status), .valid(valid));
  bind fp_mult_top test_status_z_combinations u_status_checks (.clk(clk),.valid(valid), .status(status), .a(a),   .b(b), .z(z));

  // Clock generation: 10 ns period
  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end

  // Reset generation
  initial begin
    rst_n = 0;
    #15;
    rst_n = 1;
  end

  // Wait 3 cycles for pipeline latency of DUT output
  task automatic wait_for_dut_output();
    repeat(3) @(posedge clk);
  endtask

  // Enum for rounding modes
  typedef enum logic [2:0] {
    IEEE_near = 3'd0,
    IEEE_zero = 3'd1,
    away_zero = 3'd2,
    IEEE_pinf = 3'd3,
    IEEE_ninf = 3'd4,
    near_up = 3'd5
  } rounding_e;

  // Convert enum to string for golden model or external function
  function string round_to_string(rounding_e r);
    case(r)
      IEEE_near:  return "IEEE_near";
      IEEE_zero:  return "IEEE_zero";
      away_zero:  return "away_zero";
      IEEE_pinf:  return "IEEE_pinf";
      IEEE_ninf:  return "IEEE_ninf";
      near_up:    return "near_up";
      default:    return "IEEE_near";
    endcase
  endfunction

  // Enum for corner cases
  typedef enum logic [3:0] {
    pos_signaling_nan,
    neg_signaling_nan,
    pos_quiet_nan,
    neg_quiet_nan,
    pos_inf,
    neg_inf,
    pos_normal,
    neg_normal,
    pos_denormal,
    neg_denormal,
    pos_zero,
    neg_zero
  } case_type_e;

  // Get the 32-bit pattern for each corner case
  function logic [31:0] get_corner_case(case_type_e c);
    case(c)
      pos_signaling_nan: return 32'h7F800001;
      neg_signaling_nan: return 32'hFF800001;
      pos_quiet_nan:     return 32'h7FC00000;
      neg_quiet_nan:     return 32'hFFC00000;
      pos_inf:           return 32'h7F800000;
      neg_inf:           return 32'hFF800000;
      pos_normal:        return 32'h3F800000;
      neg_normal:        return 32'hBF800000;
      pos_denormal:      return 32'h00000001;
      neg_denormal:      return 32'h80000001;
      pos_zero:          return 32'h00000000;
      neg_zero:          return 32'h80000000;
      default:           return 32'h00000000;
    endcase
  endfunction

  // Variables for testbench
  string rstr;
  logic [31:0] gold_z;

  // Testbench main procedure
  initial begin
    wait (rst_n == 1);
    @(posedge clk);

    test_random_values();
    test_corner_cases();

    $display("All tests completed.");
    $finish;
  end

  // Test with random inputs
  task automatic test_random_values();
    string testname = "Random values test";
    $display("Starting %s", testname);

    for (int ridx = 0; ridx <= 5; ridx++) begin
      rounding_e r = rounding_e'(ridx);
      round = r;
      rstr = round_to_string(r);

      for (int i = 0; i < 5; i++) begin
        a = $urandom;
        b = $urandom;

        gold_z = multiplication(rstr, a, b);

        @(posedge clk);
        wait_for_dut_output();

        if (z !== gold_z) begin
          $error("Mismatch for round=%s a=%h b=%h: got z=%h, expected=%h", rstr, a, b, z, gold_z);
        end
      end
    end

    $display("%s passed", testname);
  endtask

  // Test with corner cases
  task automatic test_corner_cases();
    string testname = "Corner cases test";
    $display("Starting %s", testname);

    for (int ridx = 0; ridx <= 5; ridx++) begin // ridx is rounding index
      rounding_e r = rounding_e'(ridx);
      round = r;
      rstr = round_to_string(r);

      for (int i = 0; i <= 11; i++) begin
        for (int j = 0; j <= 11; j++) begin
          a = get_corner_case(case_type_e'(i));
          b = get_corner_case(case_type_e'(j));

          gold_z = multiplication(rstr, a, b);

          @(posedge clk);
          wait_for_dut_output();

          if (z !== gold_z) begin
            $error("Mismatch for round=%s a=%h b=%h: got z=%h, expected=%h", rstr, a, b, z, gold_z);
          end
        end
      end
    end

    $display("%s passed", testname);
  endtask

endmodule
