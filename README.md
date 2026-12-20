# Deficit-Round-Robin-Arbiter-in-Verilog-HDL
4-requester Deficit Round Robin arbiter in Verilog HDL with byte-level fairness, verified in Icarus Verilog and implemented in Xilinx Vivado.

# Deficit Round Robin (DRR) Arbiter in Verilog HDL

A 4-requester **Deficit Round Robin arbiter** written in Verilog HDL. It shares one resource between four requesters fairly **in bytes, not in turns**, so a requester cannot grab more bandwidth just by sending bigger packets.

Verified with Icarus Verilog and GTKWave. Synthesized, implemented and bitstream-generated in Xilinx Vivado with no timing violations.

---

## Table of Contents

1. [Overview](#1-overview)
2. [Why DRR? (the problem)](#2-why-drr-the-problem)
3. [How DRR works (the idea)](#3-how-drr-works-the-idea)
4. [Hardware architecture](#4-hardware-architecture)
5. [Interface and parameters](#5-interface-and-parameters)
6. [Design decisions](#6-design-decisions)
7. [File hierarchy](#7-file-hierarchy)
8. [How to run the simulation](#8-how-to-run-the-simulation)
9. [Viewing waveforms in GTKWave](#9-viewing-waveforms-in-gtkwave)
10. [Verification and results](#10-verification-and-results)
11. [FPGA implementation](#11-fpga-implementation)
12. [Limitations and future work](#12-limitations-and-future-work)
13. [Author](#13-author)

---

## 1. Overview

| Item | Value |
|---|---|
| Requesters | 4 (A, B, C, D = index 0 to 3) |
| Packet size | 9 bits per requester (up to 511 bytes) |
| Quantum | 64 (parameter in the code) |
| Deficit counter | 9 bits per requester, saturating at 511 |
| Grant | one-hot, 1-clock pulse |
| Transfer time | 1 clock (no handshake in this version) |
| Language | Verilog HDL |

---

## 2. Why DRR? (the problem)

An **arbiter** is a referee. Several requesters want one shared resource (a bus, a link, a memory port), but only one can use it at a time.

**Plain round robin** gives every requester one turn per round. That is fair in *turns* but not in *bytes*: if A sends 20-byte packets and B sends 200-byte packets, B gets 10 times more bandwidth.

**DRR fixes this** by making fairness about bytes served, using a credit counter (the *deficit*) for every requester.

---

## 3. How DRR works (the idea)

Think of a canteen. The owner visits each student in turn:

1. **Visit:** the owner gives the student a coupon worth the *quantum* (64).
2. **Spend while you can:** the student buys items while the next item costs no more than the credit.
3. **Save the change:** if the next item is too expensive, the leftover credit stays with the student (the *deficit*) and the owner moves on. Next visit, a new quantum is added on top.
4. **No hoarding:** if the student has nothing left to buy (queue empty), the credit is reset to 0.

In algorithm form:

```
for each requester i, in circular order:
    if queue[i] is empty:  deficit[i] = 0; go to next
    deficit[i] += QUANTUM            // once per visit
    while head packet fits in deficit[i]:
        send it; deficit[i] -= size
    keep the leftover; go to next
```

Big packets are never starved. They wait a few visits while credit builds up, and nobody else is blocked meanwhile.

---

## 4. Hardware architecture

Hardware has no `while` loop, so the loop is turned into one decision per clock about the requester at `idx`.

**State:** `deficit[0..3]` (9 bits each), `idx` (2 bits, whose turn it is), `need_QUANTUM` (1 bit, "quantum not yet added in this visit").

**Combinational wires:**
- `valid = req[idx] && pkt[idx] != 0`
- `sum = need_QUANTUM ? min(deficit[idx] + QUANTUM, 511) : deficit[idx]`

**Decision every clock:**

| Condition | Deficit | Pointer | Grant |
|---|---|---|---|
| not valid (empty or zero size) | reset to 0 | advance | none |
| valid and `sum >= pkt` | `sum - pkt` | **stay** (may serve again) | one-hot `idx` |
| valid and `sum < pkt` | keep `sum` (carry over) | advance | none |

`need_QUANTUM` is cleared on a grant and set whenever the pointer advances, so the quantum is added **exactly once per visit**. Computing `sum` as a wire lets the quantum be added and compared in the same clock without reading a stale register value.

---

## 5. Interface and parameters

| Port | Dir | Width | Description |
|---|---|---|---|
| `clk` | in | 1 | clock |
| `rst` | in | 1 | synchronous active-high reset |
| `req` | in | 4 | `req[i] = 1` means queue i has a packet |
| `packet_size` | in | 36 | four 9-bit head-packet sizes: A = [8:0], B = [17:9], C = [26:18], D = [35:27] |
| `grant` | out | 4 | one-hot, 1-clock pulse for the winner |

Quantum (64) and the saturation limit (511) are constants in the code.

---

## 6. Design decisions

- **One-hot, registered grant** with a default of `grant <= 0` each clock, so a grant is always a clean single-cycle pulse.
- **Saturation at 511.** The clamp must be at least the largest packet (511), otherwise a big packet could never be served. The sum is evaluated in a wider context so it does not wrap.
- **Reset on empty or zero-size packet** prevents credit hoarding and avoids deadlock.
- **1-clock transfer model.** After a grant the arbiter re-checks the same requester on the next edge, so the surrounding logic must present the next packet size and `req` immediately. A `done` handshake for multi-cycle transfers is listed as future work.

---

## 7. File hierarchy

All files sit together in the repository root (no folders):

```
poster.png      project poster / architecture overview
DRRA.v          RTL design (DRR arbiter)
tb_DRRA.v       testbench (directed tests + fairness test)
README.md       this file
dump.vcd        waveform dump produced by the simulation
```

---

## 8. How to run the simulation

Requirements: [Icarus Verilog](https://bleyer.org/icarus/) and [GTKWave](https://gtkwave.sourceforge.net/).

```bash
# 1. compile the design and testbench into a simulation executable
iverilog -o tb_DRRA.out tb_DRRA.v DRRA.v

# 2. run the simulation (prints the log and writes dump.vcd)
vvp tb_DRRA.out

# 3. open the waveform
gtkwave dump.vcd
```

- `iverilog -o tb_DRRA.out ...` compiles the Verilog sources into the executable `tb_DRRA.out`.
- `vvp tb_DRRA.out` runs that executable. The testbench calls `$dumpfile("dump.vcd")`, so the waveform file is created in the same folder.

---

## 9. Viewing waveforms in GTKWave

1. Run `gtkwave dump.vcd`.
2. In the left tree, expand `tb_DRRA` and then `dut`.
3. Select `clk`, `rst`, `req`, `packet_size`, `grant`, `idx`, `need_QUANTUM` and the `deficit` registers, then click **Append** (or **Insert**).
4. Use **Zoom Fit** to see the whole run.

What to look for:
- `grant` is never more than one bit high.
- `idx` moves on after a requester is empty or its packet does not fit.
- `deficit` grows by 64 once per visit and drops by the packet size on each grant.
- `deficit` returns to 0 when a requester has no request.

---

## 10. Verification and results

The testbench checks these cases:

| Test | What it proves |
|---|---|
| All four requesting, 511-byte packets | saturation path, slow credit build-up, every requester eventually served |
| Only B requesting, 200 bytes | idle requesters are skipped, a large packet waits about 4 visits, no deadlock |
| Only A requesting, 20 bytes | several grants in one visit (credit spent while it lasts) |
| A = 20 and B = 200 together | different packet sizes share fairly |
| Zero-size packet | skipped, no hang |
| Only D requesting | pointer reaches the last requester |
| Mid-run reset | all state returns to a clean start |
| Fairness run, about 3200 clocks | byte fairness |

### Fairness result

A sends 20-byte packets, B sends 200-byte packets, both always have data:

```
A: packets = 1363, bytes = 27260
B: packets = 136,  bytes = 27200
difference (A - B) = 60 bytes
```

Both requesters received almost identical bandwidth even though A sent about 10 times more packets. Plain round robin would give B about 10 times the bytes of A. The gap is bounded by roughly one quantum plus one packet and does not grow with simulation time.

---

## 11. FPGA implementation

The design was synthesized, implemented and taken to bitstream generation in Xilinx Vivado with no timing violations reported.

---

## 12. Limitations and future work

- Add a `done` / `ack` handshake for multi-cycle transfers.
- Make the number of requesters, packet width and quantum parameters.
- Per-requester quantum (weighted DRR) for priority or bandwidth classes.
- Self-checking testbench with automatic PASS/FAIL and a queue model.
- Formal checks for one-hot grant and bounded unfairness.

---

## 13. Author

**TIRTH ANDHARIYA**
LinkedIn: https://www.linkedin.com/in/tirthandhariya/
GitHub: https://github.com/tirth24102006
