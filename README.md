# AES-128 Power Analysis: DPA, Multi-bit DPA and CPA

Recovering the full 16-byte AES-128 key from 108,000 power traces with four
side-channel attacks written from scratch in MATLAB.

Homework 2 for *Hardware Security and Trust* (Dr. Jahanian),
Faculty of Computer Engineering, Shahid Beheshti University.

**Author:** Alireza Mokhtari

---

## Result

Every attack recovers the same key, independently:

```
01 02 03 04 05 06 07 08 09 0A 0B 0C 0D 0E 0F 10
```

All numbers below are written by the MATLAB scripts in [`code/matlab`](code/matlab)
to [`data/`](data) on MATLAB R2025b.

| Attack | Bytes recovered | Runtime (16 bytes, 108,000 traces) | Mean peak score |
|---|---:|---:|---:|
| DPA, 1-bit (LSB of S-box output) | 16 / 16 | 8.8 s | DoM 0.00007 |
| DPA, 2-bit (4 groups) | 16 / 16 | 8.4 s | DoM 0.00013 |
| DPA, 3-bit (8 groups) | 16 / 16 | 9.0 s | DoM 0.00020 |
| CPA (Pearson, Hamming weight) | 16 / 16 | 6.9 s | \|r\| 0.0588 |

### How many traces are needed?

Mean guessing entropy: the rank of the correct key byte among the 256 guesses
(1 = recovered). Lower is better.

| Traces | CPA | DPA 2-bit | DPA 3-bit | DPA 1-bit |
|---:|---:|---:|---:|---:|
| 1,000 | 92.8 | 108.1 | 139.5 | 140.8 |
| 2,000 | 48.1 | 92.6 | 113.7 | 107.8 |
| 4,000 | 9.0 | 115.0 | 122.1 | 128.0 |
| 8,000 | 1.7 | 95.4 | 92.8 | 90.6 |
| 16,000 | 1.0 | 42.1 | 32.9 | 75.7 |
| 32,000 | 1.0 | 1.0 | 1.2 | 7.2 |
| 64,000 | 1.0 | 1.0 | 1.0 | 1.1 |
| 108,000 | 1.0 | 1.0 | 1.0 | 1.0 |

Full key recovery:

| Attack | Traces for all 16 bytes |
|---|---:|
| CPA | 16,000 |
| DPA 2-bit | 32,000 |
| DPA 3-bit | 64,000 |
| DPA 1-bit | 108,000 |

![Mean guessing entropy](figures/fig1_guessing_entropy.png)
![Traces needed for a full key](figures/fig3_traces_needed.png)

## How it works

In the first AES round each key byte can be attacked on its own, because the
S-box output depends on one plaintext byte and one key byte only:

```
SOut[i] = SBOX( Plaintext[i] XOR Key[i] )
```

That turns a 2^128 search into 16 independent problems with 256 candidates.
The leakage model is the Hamming weight of the S-box output:

```
Leakage(t, k) = HW( SBOX( P[t] XOR k ) )
```

- **DPA (1-bit):** split traces by the LSB of the S-box output and take the
  difference of the two group means at each sample.
- **Multi-bit DPA:** group by the 2 or 3 low bits (4 or 8 groups) and take the
  distance between the highest and lowest group mean.
- **CPA:** correlate the Hamming weight with the measured voltage (Pearson r).

### Why it is fast

The reference code loops over every key guess and every trace. But the binning
only depends on the plaintext byte, not on the key guess. So the traces are
summed once per byte value (256 bins of 701 samples), and scoring all 256 key
guesses becomes a single matrix product:

```
G[v, :] = sum of traces where Plaintext[i] == v      (256 x 701)
Q[v, :] = sum of squared traces                      (256 x 701)
C[v]    = number of those traces                     (256 x 1)
```

Result: the whole 16-byte attack drops from hours to about 7 to 9 seconds with
identical output.

### Things the data shows

- Real leakage sits in samples 340 to 690; the 100:800 window (701 samples) is
  the right choice. DPA over the full 1,841 samples fails because the noise
  outside the window buries the peak.
- On the 54,000-trace subset, 1-bit DPA recovers only 13 of 16 bytes (bytes 5,
  13 and 15 are wrong). It needs the full dataset.
- CPA is about 6.8x more trace-efficient than 1-bit DPA. At 4,000 traces it
  already ranks 9 bytes first, while its mean rank is still 9.0.

## Repository layout

```
assignment/   homework statement (English)
report/       HW02_Report.pdf + .html  and  HW02_Explanation.pdf + .html
slides/       presentation.pdf + .html (17 slides) and speaker_notes.txt
code/matlab/  all attacks, evaluation and figures
code/matlab_reference/  the reference code given with the assignment
data/         JSON results written by MATLAB
figures/      the six figures, drawn by make_figures.m
```

## Running it

Everything runs in MATLAB (tested on R2025b). Put the dataset next to the
code as `data100/`, then:

```matlab
cd code/matlab

run_cpa               % CPA                      -> data/cpa_result.json
run_dpa1              % 1-bit DPA                -> data/dpa1_result.json
run_multibit_dpa(2)   % 2-bit DPA                -> data/dpa2_result.json
run_multibit_dpa(3)   % 3-bit DPA                -> data/dpa3_result.json
run_ge                % guessing entropy, 8 sizes -> data/ge_results.json
export_ge_details     % per-byte ranks at 4k, 16k -> data/ge_details.json
export_curves         % curves for byte 10        -> data/curves.json
make_figures          % all six figures           -> figures/*.png
```

To run an attack on fewer traces, pass the count:

```matlab
run_cpa(16000)
run_dpa1(54000)
run_multibit_dpa(2, 32000)
```

### Data

The dataset (`traces.mat` and `inputs.mat`, about 725 MB) is provided with the
assignment and is not committed here. `data100/` holds 108,000 traces of 1,841
samples and the matching 16-byte plaintexts; `data50/50k/` is a 54,000-trace
subset. `pa_paths.m` finds `data100/` by walking up from the code folder.

## Reference

- P. Kocher, J. Jaffe, B. Jun, "Differential Power Analysis", CRYPTO 1999.
- E. Brier, C. Clavier, F. Olivier, "Correlation Power Analysis with a
  Leakage Model", CHES 2004.
- S. Mangard, E. Oswald, T. Popp, "Power Analysis Attacks: Revealing the
  Secrets of Smart Cards", Springer, 2007.
