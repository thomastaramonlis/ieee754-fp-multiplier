`timescale 1ns/1ps
`include "multiplication.sv"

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
