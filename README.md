# IEEE-754 Single-Precision Floating-Point Multiplier

A single-precision (32-bit) floating-point multiplier in SystemVerilog, with rounding modes, exception flags, and SystemVerilog Assertions (SVA) for the status outputs. Coursework for Digital Systems HW-II, Aristotle University of Thessaloniki.

## Design

- `fp_mult_top`: top level. Registers the inputs and the outputs, so the result appears one clock cycle after the inputs.
- `main`: computes the sign (`a[31] ^ b[31]`), the exponent sum minus bias, and the 24 × 24-bit mantissa product (48 bits).
- `normalization`: shifts the product so that the leading bit is 1, adjusts the exponent, and produces the guard and sticky bits.
- `rounding`: rounds the mantissa using the 3-bit `rnd` input and the guard and sticky bits.
- `exception_handling`: produces the status flags: zero, infinity, NaN, tiny, huge, and inexact.

## Interface

| Port | Dir | Width | Description |
|---|---|---|---|
| `clk`, `rst` | in | 1 | Clock, active-low reset |
| `a`, `b` | in | 32 | IEEE-754 single-precision operands |
| `rnd` | in | 3 | Rounding mode |
| `z` | out | 32 | Result |
| `status` | out | 8 | Flags: [0] zero, [1] inf, [2] NaN, [3] tiny, [4] huge |

## Verification

- `testbench.sv` drives `fp_mult_top` with test vectors.
- `sva_in_tb.sv` checks the relation between the status flags and the result, for example: the zero flag implies `z` has exponent 0, and the infinity flag implies exponent 255. It is bound into the testbench.

Run with Icarus Verilog (SystemVerilog support required for the assertions; `-g2012`):

```bash
iverilog -g2012 -o sim tb/testbench.sv tb/sva_in_tb.sv rtl/*.sv
vvp sim
```

## Known limitations

- The design is for the multiplication operation only.
- Test coverage is limited to the vectors in `testbench.sv`.

## Author

Thomas Taramonlis (AEM 10713), Electrical and Computer Engineering, Aristotle University of Thessaloniki
