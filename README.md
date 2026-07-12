# alu-cla-fsm-multiplier
4-bit ALU in Verilog with a Carry-Look-Ahead adder and an FSM-controlled multiplier
# Parameterized ALU with Carry-Look-Ahead Adder and FSM-Controlled Multiplier

A 4-bit ALU built in Verilog. Started as a basic ALU project, then extended it in two ways to make it closer to how real hardware handles arithmetic: a Carry-Look-Ahead adder instead of ripple-carry, and a multi-cycle multiplier controlled by an FSM.

## Repository structure

```
src/
├── basic/          -- original single-cycle ALU with CLA adder
│   ├── full_adder.v
│   ├── ripple_adder.v
│   ├── cla_adder_4bit.v
│   └── alu.v
└── enhanced/        -- FSM-controlled multiplier extension
    ├── adder8_from_cla.v
    ├── mult_fsm.v
    └── alu_advanced.v
sim/                 -- testbenches for both versions
├── tb_cla_vs_ripple.v
├── tb_alu.v
└── tb_alu_advanced.v
```

## Why I didn't just use a normal adder

Most basic ALU projects use `+` or a simple ripple-carry adder. I built both, so I could actually compare them:

- `src/basic/ripple_adder.v` — chains 1-bit full adders together. Each bit waits for the previous bit's carry, so it gets slower as the width grows.
- `src/basic/cla_adder_4bit.v` — computes all the carries in parallel using Generate/Propagate logic instead of waiting for them to ripple through.

I verified the two against each other with a testbench (`sim/tb_cla_vs_ripple.v`) before trusting the CLA version inside the actual ALU.

### The CLA math (short version)

For each bit:
- **Generate (G)** = `a & b` → this bit produces a carry on its own, no matter what
- **Propagate (P)** = `a ^ b` → this bit passes along a carry if one arrives

Once G and P are known for every bit (computed instantly from the inputs), every carry can be written directly:
```
C1 = G0 | (P0 & C0)
C2 = G1 | (P1 & G0) | (P1 & P0 & C0)
C3 = G2 | (P2 & G1) | (P2 & P1 & G0) | (P2 & P1 & P0 & C0)
C4 = G3 | (P3 & G2) | (P3 & P2 & G1) | (P3 & P2 & P1 & G0) | (P3 & P2 & P1 & P0 & C0)
```
None of these depend on each other, so all four can be computed at the same time instead of one after another — that's the whole speed-up over ripple-carry.

## Basic ALU operations (single-cycle)

`src/basic/alu.v` — opcode is 3 bits, all combinational, result ready the same cycle:

| Opcode | Operation |
|---|---|
| 000 | ADD |
| 001 | SUB |
| 010 | AND |
| 011 | OR |
| 100 | XOR |
| 101 | Shift Left |
| 110 | Shift Right |
| 111 | SLT (Set Less Than) |

Subtraction reuses the same CLA adder — no separate subtractor. `B` gets bit-flipped and `Cin` set to 1, so `A - B` becomes `A + (~B) + 1`, the standard two's complement trick.

Flags: Zero, Carry, Overflow, Negative.

## Extension: FSM-controlled multiplier

The operations above all finish in one clock cycle. Multiplication can't — it's inherently a repeated add-and-shift process, so I added it as a **separate multi-cycle unit controlled by a small FSM** (`src/enhanced/`), instead of trying to force it into the same single-cycle path.

### The algorithm: shift-and-add

Same idea as multiplying by hand — look at one bit of the multiplier at a time, add a shifted copy of the multiplicand if that bit is 1, then shift both operands and move to the next bit. Repeat once per bit.

### The FSM states (`src/enhanced/mult_fsm.v`)

- **IDLE** — waiting for `start`. On start, load the operands.
- **ADD** — if the current multiplier bit is 1, add the multiplicand into the running product.
- **SHIFT** — shift multiplicand left, multiplier right, move to the next bit.
- **DONE** — after 4 rounds, raise `done` and go back to IDLE.

It bounces ADD → SHIFT → ADD → SHIFT... four times (once per bit) before reaching DONE.

### Why it needs a start/done handshake

The other ops give you an answer instantly. Multiplication takes 4 clock cycles, so the ALU needs a way to say "still working, don't read the answer yet" versus "answer is ready now":

- `start` — pulse for 1 cycle to begin
- `busy` — high while the FSM is stepping through ADD/SHIFT
- `done` — high for 1 cycle once the product is valid

### Reusing the CLA adder

The multiplier's internal addition step (`src/enhanced/adder8_from_cla.v`) is built from **two of my existing 4-bit CLA adders chained together** to make an 8-bit adder, instead of just writing `+`. Kept it consistent with the rest of the project instead of introducing a totally separate adder implementation.

## Files

| File | Description |
|---|---|
| `src/basic/full_adder.v` | single-bit full adder, the base building block |
| `src/basic/ripple_adder.v` | 4-bit ripple-carry adder (comparison baseline only) |
| `src/basic/cla_adder_4bit.v` | the CLA adder used everywhere else in the project |
| `src/basic/alu.v` | original single-cycle ALU (8 combinational ops) |
| `src/enhanced/adder8_from_cla.v` | 8-bit adder built from two CLA adders, used inside the multiplier |
| `src/enhanced/mult_fsm.v` | FSM-controlled shift-and-add multiplier |
| `src/enhanced/alu_advanced.v` | combines the original ALU with the FSM multiplier (opcode 1000 = MUL) |
| `sim/tb_cla_vs_ripple.v` | checks CLA output matches ripple-carry for 50 random cases |
| `sim/tb_alu.v` | self-checking testbench for the original 8-op ALU (200 random cases) |
| `sim/tb_alu_advanced.v` | self-checking testbench for the enhanced ALU: 100 combinational cases + 20 multiplier cases (waits for `done` before checking) |

## Running it (Vivado)

1. Add everything under `src/` as Design Sources
2. Add everything under `sim/` as Simulation Sources
3. Set whichever testbench you want as Top
4. Simulation Settings → set `xsim.simulate.runtime` to `-all` (needed for the sequential testbenches, since they run for multiple clock cycles)
5. Run Behavioral Simulation, check the Tcl Console

## Test results

```
Comparison test complete.  (50/50 MATCH, CLA vs ripple-carry)

ALL 200 TESTS PASSED.  (original 8-op ALU)

ALL TESTS PASSED (combinational ops + FSM multiplier).  (enhanced ALU)
```

## A bug I actually hit (and why it happened)

When I first wrote `tb_alu_advanced.v`, I declared the `expected` variable as 8-bit (needed to hold the multiplier's product, up to 225). But that meant Verilog computed the *combinational* op checks (ADD, SUB, SHL, etc.) at 8-bit width too — so e.g. `9 + 9` came out as `18` in the testbench, while my actual ALU correctly wraps that to `2` at its real 4-bit width. Ten tests "failed" that weren't actually bugs in the ALU — it was a width mismatch in my own testbench's golden model. Fixed it by using two separate expected variables sized to match what's actually being checked (`expected_comb` at 4 bits, `expected_mul` at 8 bits).

## What I'd add next

- Extend the CLA to 8/16-bit using a hierarchical (2-level) lookahead structure, since a flat CLA equation gets unreasonably large past 4 bits
- Add a divider using the same shift-subtract idea, reusing the same FSM pattern
- Use this exact ALU (with its FSM multiplier) as the execute-stage ALU in a pipelined processor — my next project

## What I learned

Getting the CLA math right was one thing, but debugging my own testbench's width mismatch taught me something I didn't expect going in — that verification code needs just as much care as the design itself, since a wrong "expected" value looks exactly like a real design bug until you actually trace through why.
