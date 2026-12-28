"""Software baseline: 4x4 signed 8-bit matrix multiplication.
Creates the reference results that the Verilog design is checked against."""
import time
import numpy as np

N = 4
rng = np.random.default_rng(42)            # fixed seed -> same matrices every run
A = rng.integers(-128, 128, size=(N, N), dtype=np.int64)
B = rng.integers(-128, 128, size=(N, N), dtype=np.int64)

def matmul_loops(A, B):
    """Plain triple loop: one multiply-add at a time (what a simple processor does)."""
    n = len(A)
    C = [[0] * n for _ in range(n)]
    for i in range(n):
        for j in range(n):
            acc = 0
            for k in range(n):
                acc += int(A[i][k]) * int(B[k][j])
            C[i][j] = acc
    return np.array(C, dtype=np.int64)

C_loops = matmul_loops(A, B)
C_numpy = A @ B
assert (C_loops == C_numpy).all(), "loop and numpy results differ!"

def avg_time(fn, repeats=20000):
    t0 = time.perf_counter()
    for _ in range(repeats):
        fn()
    return (time.perf_counter() - t0) / repeats

t_loops = avg_time(lambda: matmul_loops(A, B), 2000)
t_numpy = avg_time(lambda: A @ B, 20000)

print("Matrix A:\n", A)
print("Matrix B:\n", B)
print("Expected C = A x B:\n", C_numpy)
print(f"\nMultiply-add operations needed: {N**3}")
print(f"Pure-Python loops : {t_loops*1e6:9.2f} microseconds per multiplication")
print(f"NumPy             : {t_numpy*1e6:9.2f} microseconds per multiplication")
print(f"Largest |value| in C: {np.abs(C_numpy).max()}  (accumulator must hold this)")

# Save files the Verilog testbench can read later (decimal, one value per line)
for name, M in (("A", A), ("B", B), ("C_expected", C_numpy)):
    np.savetxt(f"{name}.txt", M.flatten(), fmt="%d")
print("\nSaved A.txt, B.txt, C_expected.txt")
