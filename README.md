# FPGA-Based AI Hardware Accelerator (matrix multiplication)

Final year project. A Verilog matrix-multiplication accelerator,
verified in simulation against a Python reference.

## Results (simulation, 4x4 signed 8-bit matrices)
| Version | Cycles per multiply | Matches Python |
|---|---|---|
| 1 MAC (sequential) | 82 | Yes |
| 4 MACs (parallel) | 22 | Yes |

## Files
- rtl/: mac.v, matmul4.v (1 MAC), matmul4_par.v (4 MACs)
- tb/: testbenches (run in Icarus Verilog / EDA Playground, option -g2012)
- sw/baseline.py: Python reference and timing
- results/: simulation logs and waveforms

## Next steps
Implement on an FPGA board, measure real clock speed, connect to an AI model.

Authors: Fatima Akhtar, Zubeda
