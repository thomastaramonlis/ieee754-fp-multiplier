`include "main.sv"
`timescale 1ns/1ps
module fp_mult_top (
     clk, rst, rnd, a, b, z, status
);

    input logic [31:0] a, b;  // Floating-Point numbers	 
    input logic [2:0] rnd; // Rounding signal
    output logic [31:0] z;    // a ± b
    output logic [7:0] status;  // Status Flags 
    input logic clk, rst; 
    
    logic [31:0] a1, b1;  // Floating-Point numbers
    logic [2:0] rnd1; // Rounding signal
    logic [31:0] z1;    // a ± b
    logic [7:0] status1;  // Status Flags 
    
    // Instantiation της main module
    main multiplier (
        .clk(clk),
        .rst_n(rst),
        .a(a1),
        .b(b1),
        .rnd(rnd1),
        .z(z1),
        .status(status1)
    );

    always @(posedge clk)
        if (!rst)
            begin 
                a1 <= '0;
                b1 <= '0;
                rnd1 <= '0;
                z <= '0;
                status <= '0;
            end
        else
        	begin
              a1 <= a;
              b1 <= b;
              rnd1 <= rnd;
              z <= z1;
              status <= status1;
            end

endmodule

