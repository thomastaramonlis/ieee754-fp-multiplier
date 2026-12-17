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
