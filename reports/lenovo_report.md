# Lenovo report: phases L0, L1 and L3 pilot

Status on 18 December 2026: L0, L1, pilot, CPU/GPU check and coarse scan and full campaign done. Final results are in section F; the hidden-impairment extension (Option B) is in section G. Confidently wrong bits (p_cw) are in section H, the tau sweep and ensembles in section I. **Read section A first.** No git repository exists on this machine (the author asked to work without GitHub), so files are saved locally and nothing is committed.

## A. Critical: the paper's code carries failed blocks into later slots

`hGetFeaturesAndLabels_R5.m` (and R5c, R5e) never clears the LDPC decoder's soft buffer. After a CRC failure, `nrULSCHDecoder` keeps the LLRs and adds them to the next slot, which carries a different block. The MathWorks R2025b code calls `resetSoftBuffer` in this situation; the paper's scripts do not contain that call. One failure can therefore cause a run of failures.

Same seeds, same slots, only the buffer clearing changed (200 slots per point, SNR at 10% BLER in dB):

| Scenario | Stream | Paper | Rerun, not cleared | Rerun, cleared |
|---|---|---|---|---|
| Baseline | R0 / R1 / R3 | 6.33 / 6.35 / 6.36 | 6.33 / 6.35 / 6.36 | 6.14 / 6.23 / 6.25 |
| Doppler 500 Hz | R0 / R1 / R3 | 12.36 / fail / 12.36 | 12.36 / fail / 12.36 | 9.59 / **17.14** / 10.05 |
| Delay 30 ns | R0 / R1 / R3 | 12.27 / 14.23 / 12.28 | 12.27 / 14.23 / 12.28 | 12.08 / **12.38** / 12.11 |

- The 1.95 dB gain of R3 over R1 at 30 ns becomes 0.27 dB.
- R1 does not fail at 500 Hz; R3 is still about 7 dB better there.
- The uncleared rerun equals the published values, so the published values contain this error. All BLER results from these scripts are affected in principle; only these three scenarios were compared.
- The cleared column still uses one correlated fading realisation per point, so it is evidence of the error, not a replacement result. The new campaign corrects both problems.

### Evidence for section A

**HARQ retransmission was off and each slot carried a new block** (`hGetFeaturesAndLabels_R5.m`):

```matlab
14  simParameters.PUSCHExtension.EnableHARQ     = false;
48  rvSeq = 0;
68  harqEntity = HARQEntity(0, rvSeq);
81  if harqEntity.NewData
82      trBlk = randi([0 1], trBlkSize, 1, "int8");
83      setTransportBlock(encodeULSCH, trBlk, harqEntity.HARQProcessID);
```

`HARQEntity.m` line 362 sets `NewData = (TransmissionNumber == 0)`. With a one-entry redundancy-version sequence this holds in every slot, so a new random block is sent every time.

**Runs of failures.** Paper seeding, 200 slots per point, pooled over the 8 points from 4 to 18 dB. Kept = paper code; cleared = only the buffer clearing added. The longest run excludes points where every slot failed.

| Scenario | Receiver | P(fail) kept | P(fail) cleared | P(fail given previous failed) kept | same, cleared | Longest run kept | Longest run cleared |
|---|---|---|---|---|---|---|---|
| Baseline | R0 | 0.139 | 0.099 | 1.000 (220/220) | 0.918 (145/158) | 143 | 112 |
| Baseline | R1 | 0.144 | 0.122 | 1.000 (229/229) | 0.985 (191/194) | 146 | 139 |
| Baseline | R3 | 0.154 | 0.130 | 1.000 (244/244) | 0.971 (201/207) | 157 | 150 |
| 500 Hz | R0 | 0.538 | 0.190 | 1.000 (856/856) | 0.706 (214/303) | 199 | 24 |
| 500 Hz | R1 | 0.968 | 0.407 | 1.000 (1540/1540) | 0.706 (459/650) | 199 | 49 |
| 500 Hz | R3 | 0.545 | 0.221 | 1.000 (867/867) | 0.756 (266/352) | 199 | 24 |
| 30 ns | R0 | 0.256 | 0.216 | 1.000 (404/404) | 0.991 (340/343) | 108 | 108 |
| 30 ns | R1 | 0.296 | 0.231 | 1.000 (468/468) | 0.978 (360/368) | 114 | 110 |
| 30 ns | R3 | 0.263 | 0.224 | 1.000 (416/416) | 0.986 (352/357) | 113 | 113 |

With the buffer kept, no receiver ever passed a slot after a failed one: the first failure fails every remaining slot of that SNR point. The cleared probabilities stay high for baseline and 30 ns because the paper's slots share one slowly varying channel. Values at each SNR: `results/lenovo/L0_repro/failure_runs.csv`.

## B. Campaign script and checks

- `code/campaign/campaign_run.m`, SHA-256 `48b5440e07fdedeee3811698e583b223fca86d544a39e590b5b1b79719dddb8e` (version 2, with C1 to C6; version 1 was `26c99dec52089a26e7d328dd9e1804c8cc8853480b4575fa37aaf1ba2d1e19a4` and is kept as text in `code/campaign/superseded/`). Hashes of all inputs are in `code/campaign/SHA256SUMS`. The file is set read-only and its hash is written in every result row.
- **Seed deviation.** The decided formula 1e9*scenarioIdx exceeds MATLAB's stream limit (2^32) from scenario 5 on. Used for all scenarios: `1e8*scenarioIdx + 1e6*snrIdx + 1e3*seedIdx + slotIdx`. It remains unique. Approved on 18 December. snrIdx = 2*(SNR+10)+1 on the 0.5 dB grid; slotIdx runs from 0.
- **Paper check.** With the original seeding and no clearing, the script reproduces the earlier per-slot d exactly (difference 0) and the same BLER at 4 of 4 points.
- **Independence.** Lag-1 correlation of the channel gain over 200 slots (chance level about 0.07):

| Scenario | Campaign, gain | Campaign, mean removed | Paper seeding, gain |
|---|---|---|---|
| Baseline | 0.104 | 0.108 | 1.000 |
| TDL-B | 0.036 | 0.042 | 1.000 |
| Doppler 500 Hz | 0.084 | 0.084 | 0.670 |
| CDL-D (line of sight) | 0.915 | 0.066 | 1.000 |
| TDL-D (line of sight) | 0.898 | 0.098 | 1.000 |

  The line-of-sight profiles have a fixed direct path, so their raw gain correlates by construction. The random part does not.
- **Parallel runs** give the same CRC results as serial runs (20 slots; largest relative difference in any value 1.3e-13).
- **Version check.** The checks above ran on version 1. Version 2 gives exactly the same 200 baseline records at 10 dB (34 of 34 data columns) when run on a worker, as version 1 was. Run serially, `nmse_LMMSE_dB` and `nvar_LMMSE` differ by rounding only (at most 6e-13 relative).
- **CPU against GPU (replaces L2 on the Mac).** Baseline, 10 dB, seed 1, 200 slots: 0 CRC differences for R0, R1-LS, R1-LMMSE and R3. Coded-bit error counts, d, vote fractions and all R5 and R5c decisions are identical. Median slot time was 171 ms with the GPU and 464 ms without.
- **R1-LMMSE (approved 18 December).** Mean |dSym|^2 is 1 (every pilot, 200 slots, AddPos 0 to 2, QPSK and 16-QAM), so no normalisation was added. Separable Wiener interpolation with an exponential delay profile and Jakes time correlation. Delay spread, Doppler and noise ratio are chosen per slot from the pilots by maximum likelihood; no true parameter is used. With one DM-RS symbol (AddPos 0) Doppler cannot be observed, so the estimate is recorded as NaN and the channel is held constant in time. The Mac handover's specification, if any, was not available here.
- **Combined scenarios**, indices 17 to 22, other parameters at baseline: C1 AddPos 2 + 500 Hz; C2 AddPos 2 + 200 Hz; C3 500 Hz + 1000 ns; C4 QPSK + 500 Hz; C5 TDL-E + 200 Hz; C6 30 ns + 500 Hz.
- **Operating-point rollback.** Reported at the simulated SNR nearest to each detector's own 10% BLER crossing, never averaged over SNR. Confirmed on 18 December. Rollback against SNR is saved for every rule in `summary_rollback.csv`; for the CRC rules it is the share of slots in which R3 fails its CRC.

## C. L3 pilot (baseline, seed 1, 200 slots per point)

| SNR | R0 | R1-LS | R1-LMMSE | R3 | R5 (LS) | R5c (LS) |
|---|---|---|---|---|---|---|
| 6 dB | 0.375 | 0.450 | 0.390 | 0.435 | 0.435 | 0.435 |
| 10 dB | 0.055 | 0.085 | 0.065 | 0.065 | 0.065 | 0.065 |
| 14 dB | 0 | 0 | 0 | 0 | 0 | 0 |

One seed is too few for conclusions: at 10 dB the 95% intervals span roughly 0.03 to 0.13. Rollback at the operating point (10 dB) was 2.5% for R5 and 10.0% for R5c.

**Time.** Median 160 to 207 ms per slot with 3 workers. Sustained throughput 55.9 slots/s with 12 workers and 66.1 slots/s with 18 (60-slot timing test, baseline). Other scenarios tested had medians up to 1.27 times the baseline.

| Stage | Slots | Projected time |
|---|---|---|
| Coarse scan to find the 10% crossings (16 scenarios, 11 SNRs, 200 slots) | 35,200 | about 10 to 15 min |
| Full campaign, 16 scenarios, 9 to 17 SNR points, 10 seeds x 200 slots | 288,000 to 544,000 | about 1.2 to 3.2 h |
| Full campaign, 22 scenarios (with C1 to C6) | 396,000 to 748,000 | about 1.7 to 4.5 h |

The number of SNR points is an assumption until the coarse scan has located the crossings. These times are for this machine alone. Approved on 18 December; see sections D and E for the measured sizes.

## D. Coarse scan (22 scenarios, 11 SNRs, 200 slots, seed index 99)

48,400 slots in 694 s with 18 workers (69.8 slots/s). Seed index 99 is not used in the full campaign, so the SNR grid is not chosen from campaign data. These are planning values from 200 slots on a 2 dB grid, not results for the paper.

SNR at 10% BLER in dB, and rollback at each detector's operating point:

| Scenario | R0 | R1-LS | R1-LMMSE | R3 | Rollback R5 (LS) | Rollback R5c (LS) |
|---|---|---|---|---|---|---|
| C1 | 9.76 | 10.54 | 9.64 | none | 96.0% | 96.0% |
| C2 | 9.34 | 9.47 | 9.26 | none | 90.5% | 95.5% |
| C3 | 9.08 | 11.56 | 10.39 | 9.58 | 14.5% | 0.5% |
| C4 | 2.78 | 7.29 | 3.38 | 3.63 | 6.5% | 9.5% |
| C5 | 7.09 | 7.96 | 7.63 | 7.43 | 0.0% | 0.0% |
| C6 | 11.51 | 15.73 | 14.42 | 12.00 | 10.5% | 6.0% |
| baseline | 9.46 | 10.00 | 9.51 | 9.67 | 3.5% | 8.5% |
| chan_CDLB | 9.32 | 10.05 | 9.25 | 9.46 | 3.0% | 9.5% |
| chan_CDLD | 3.77 | 4.18 | 4.04 | 4.08 | 0.0% | 0.0% |
| chan_TDLB | 10.61 | 11.30 | 10.80 | 10.80 | 6.5% | 4.0% |
| chan_TDLC | 10.56 | 10.93 | 10.63 | 10.70 | 6.5% | 5.5% |
| chan_TDLD | 8.00 | 8.64 | 8.49 | 8.32 | 0.5% | 0.0% |
| chan_TDLE | 6.86 | 7.78 | 7.18 | 7.18 | 0.0% | 0.5% |
| dmrs_0 | 10.07 | 10.40 | 10.26 | 10.26 | 5.0% | 27.5% |
| dmrs_2 | 8.74 | 9.09 | 8.82 | none | 91.5% | 97.0% |
| dop_200 | 9.76 | 10.00 | 9.87 | 9.88 | 5.0% | 5.5% |
| dop_50 | 9.53 | 9.89 | 9.51 | 9.65 | 2.0% | 4.5% |
| dop_500 | 10.00 | 16.15 | 12.97 | 10.28 | 15.5% | 5.0% |
| ds_1000ns | 8.54 | 9.02 | 8.84 | 8.92 | 4.5% | 1.0% |
| ds_100ns | 9.88 | 10.53 | 10.13 | 10.12 | 7.0% | 23.5% |
| ds_30ns | 10.31 | 10.79 | 10.31 | 10.31 | 7.5% | 26.5% |
| mod_QPSK | 2.64 | 2.84 | 2.74 | 3.18 | 1.0% | 9.0% |

- R3 never reaches 10% BLER with AddPos 2 (dmrs_2, C1, C2): its BLER at 18 dB is 0.870, 0.905 and 0.810.
- R1-LMMSE has the same or a lower BLER than R1-LS at all 242 points.
- With the corrected decoder and independent slots, R3 is close to R1-LMMSE in many scenarios and behind it in some, for example mod_QPSK and C4.

### NMSE of the channel estimate: LMMSE / LS (dB)

Mean over 200 slots (averaged in linear units). **W** marks a point where LMMSE is worse. Nothing was tuned.

| Scenario | -2 | 0 | 2 | 4 | 6 | 8 | 10 | 12 | 14 | 16 | 18 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| C1 | -14.0/-7.8 | -15.6/-8.4 | -16.8/-9.1 | -18.4/-11.3 | -19.0/-12.6 | -19.9/-14.9 | -20.6/-15.9 | -20.9/-16.4 | -21.3/-16.8 | -21.6/-17.1 | -21.6/-17.1 |
| C2 | -15.5/-12.8 | -17.8/-13.8 | -19.0/-14.2 | -21.2/-15.6 | -22.7/-16.9 | -23.7/-18.3 | -24.7/-20.2 | -25.7/-21.7 | -26.6/-22.9 | -27.2/-23.8 | -27.8/-24.4 |
| C3 | -10.7/-3.9 | -11.8/-4.4 | -12.5/-5.4 | -13.3/-7.2 | -14.1/-9.6 | -14.2/-10.9 | -14.7/-11.8 | -14.9/-11.8 | -15.0/-12.1 | -15.2/-12.1 | -15.3/-12.2 |
| C4 | -11.6/-3.9 | -13.2/-4.7 | -13.4/-5.4 | -14.0/-7.3 | -14.1/-8.5 | -14.4/-10.2 | -14.7/-11.4 | -14.8/-11.9 | -14.8/-11.9 | -14.8/-12.1 | -15.1/-12.2 |
| C5 | -12.2/-9.4 | -13.6/-9.9 | -14.6/-10.3 | -15.9/-10.9 | -16.8/-15.3 | -18.1/-16.9 | -19.6/-18.4 | -21.2/-19.7 | -22.4/-20.7 | -23.2/-21.6 | -23.6/-22.0 |
| C6 | -10.0/-3.5 | -12.3/-4.5 | -12.7/-5.6 | -13.5/-7.5 | -13.4/-9.0 | -13.9/-10.2 | -13.6/-10.7 | -13.7/-11.1 | -13.8/-11.5 | -14.6/-11.8 | -13.8/-11.6 |
| baseline | -14.7/-14.3 | -18.0/-16.0 | -19.7/-16.4 | -22.4/-17.4 | -23.5/-18.4 | -25.3/-19.6 | -26.5/-21.4 | -27.6/-22.7 | -29.3/-24.7 | -30.2/-25.6 | -31.3/-26.9 |
| chan_CDLB | -14.7/-13.9 | -16.8/-15.4 | -18.8/-16.3 | -20.6/-17.2 | -21.5/-17.8 | -23.6/-19.3 | -24.8/-20.7 | -26.7/-22.4 | -28.5/-24.1 | -29.6/-25.1 | -31.0/-26.3 |
| chan_CDLD | -16.9/-15.4 | -18.1/-15.7 | -19.8/-16.3 | -21.2/-18.0 | -22.3/-19.8 | -23.0/-21.4 | -23.6/-22.8 | -24.8/-23.8 | -25.9/-24.5 | -27.3/-25.8 | -29.0/-27.4 |
| chan_TDLB | -11.6/-10.9 | -13.6/-11.9 | -15.8/-13.5 | -17.5/-14.9 | -19.5/-16.1 | -21.3/-17.2 | -23.1/-18.7 | -24.8/-20.3 | -26.6/-21.7 | -28.5/-23.2 | -30.2/-24.2 |
| chan_TDLC | -11.0/-10.5 | -13.0/-11.9 | -14.0/-13.0 | -15.9/-14.5 | -18.0/-15.4 | -20.0/-16.9 | -22.0/-18.3 | -23.8/-19.5 | -25.8/-21.0 | -27.5/-22.3 | -29.2/-23.3 |
| chan_TDLD | -12.9/-12.5 | -14.4/-13.6 | -15.7/-14.5 | -16.6/-14.8 | -17.7/-15.3 | -18.2/-16.7 | -18.7/-18.1 | -19.4/-19.3 | -20.5/-20.4 | -23.2/-21.2 | -26.6/-23.0 |
| chan_TDLE | -13.3/-12.8 | -14.8/-14.1 | -15.5/-15.3 | -16.6/-15.8 | -17.8/-15.6 | -19.1/-17.3 | -21.3/-19.0 | -22.6/-20.4 | -24.0/-21.7 | -24.9/-22.7 | -25.6/-23.4 |
| dmrs_0 | -13.2/-12.1 | -15.9/-13.5 | -18.0/-14.7 | -19.7/-15.9 | -22.1/-17.6 | -23.9/-19.6 | -24.4/-20.6 | -26.2/-22.7 | -27.6/-24.2 | -28.8/-25.3 | -29.5/-25.9 |
| dmrs_2 | -18.1/-15.1 | -19.0/-15.8 | -21.8/-16.4 | -23.5/-16.7 | -25.3/-17.8 | -26.2/-19.0 | -28.5/-21.3 | -29.3/-22.3 | -31.0/-24.3 | -31.4/-25.2 | -32.6/-26.4 |
| dop_200 | -15.1/-9.8 | -16.4/-10.6 | -18.1/-11.4 | -19.9/-13.4 | -21.6/-15.7 | -22.6/-17.6 | -23.5/-19.2 | -24.6/-21.2 | -25.6/-22.3 | -26.1/-22.9 | -26.1/-23.0 |
| dop_50 | -15.5/-14.2 | -17.3/-15.0 | -19.2/-15.9 | -21.2/-16.9 | -22.6/-18.0 | -24.2/-19.3 | -26.1/-21.5 | -27.4/-23.0 | -28.9/-24.4 | -29.5/-25.5 | -31.1/-26.8 |
| dop_500 | -11.4/-3.9 | -12.6/-4.5 | -13.7/-5.5 | -14.1/-7.0 | -14.6/-9.1 | -14.8/-10.9 | -14.6/-11.0 | -14.7/-11.8 | -14.5/-12.0 | -14.9/-12.1 | -15.0/-12.1 |
| ds_1000ns | -13.8/-14.0 **W** | -15.8/-15.6 | -17.2/-16.2 | -19.0/-17.0 | -20.6/-18.3 | -22.2/-19.5 | -23.6/-21.1 | -25.1/-22.7 | -26.4/-23.9 | -27.8/-24.8 | -29.4/-26.3 |
| ds_100ns | -14.4/-13.7 | -17.1/-14.8 | -20.1/-16.1 | -22.0/-16.7 | -23.2/-17.6 | -25.9/-19.1 | -26.9/-20.7 | -28.7/-22.0 | -29.7/-23.3 | -31.1/-24.9 | -31.9/-26.0 |
| ds_30ns | -15.4/-13.8 | -15.7/-14.5 | -17.7/-15.3 | -22.0/-16.5 | -22.7/-17.7 | -24.5/-18.5 | -27.9/-20.0 | -27.2/-21.3 | -31.2/-23.2 | -32.6/-24.6 | -32.8/-25.5 |
| mod_QPSK | -15.8/-14.7 | -18.4/-15.9 | -20.7/-16.8 | -21.9/-17.1 | -23.8/-18.3 | -25.4/-19.9 | -26.4/-21.2 | -27.9/-23.0 | -29.1/-24.3 | -30.2/-25.6 | -31.1/-26.5 |

LMMSE is worse at 1 of 242 points: ds_1000ns at -2 dB, by 0.20 dB. At chan_TDLD, 14 dB LMMSE is better on average but worse in more than half of the slots. Medians and shares are in `results/lenovo/coarse/summary_nmse.csv`.

## E. Full campaign

Grid: every 0.5 dB point within 2 dB of every crossing in the coarse scan (all receivers and all selection rules), 10 seeds x 200 slots. This gives 234 SNR points and 468,000 slots, projected at 1.86 h. It is below the 5 h limit, so it was started on 18 December without waiting. The grid is in `results/lenovo/campaign_grid.csv`.

In dmrs_2, C1 and C2 there is no R3 crossing, so their grids cover only the other receivers and rules.

## F. Final campaign results

**Data.** 250 SNR points x 10 seeds x 200 slots = 500,000 slots, script version 2 (`48b5440e...`). The planned 468,000 slots took 1.68 h; no run failed. A separate Python check (`code/campaign/check_records.py`) confirmed the number of records, a unique and correct seed for every slot and one script version, and reproduced the MATLAB BLER, rollback, harmful-rollback, false-trust and G2 test values exactly. Adding the configuration-aware rules changed no earlier value or interval in the summary files.

**Deviation: 16 added SNR points (32,000 slots).** Some final crossings lay up to 1 dB from the coarse ones, so the +/-2 dB windows were incomplete, and R1-LS in C6 had no crossing up to 17.5 dB. Points were added after seeing the planned results, with the same script and seed rule: C6 9.5 and 18 to 21 dB; C2 12.5; C3 7; chan_TDLC 13; dmrs_0 8; dmrs_2 11.5; dop_50 7.5; ds_1000ns 6.5; mod_QPSK 5.5. All other crossings stayed the same to 0.01 dB. List: `results/lenovo/campaign_grid_added.csv`.

### F1. SNR at 10% BLER (dB) with 95% bootstrap intervals

The last two columns are the gain of R3: positive means R3 needs less SNR. The intervals keep the pairing between receivers (1000 resamples of the slots).

| Scenario | R0 | R1-LS | R1-LMMSE | R3 | R3 gain over R1-LS | R3 gain over R1-LMMSE |
|---|---|---|---|---|---|---|
| C1 | 10.12 [9.91, 10.28] | 10.83 [10.66, 11.05] | 10.05 [9.86, 10.21] | none | n/a | n/a |
| C2 | 9.56 [9.37, 9.69] | 9.90 [9.77, 10.15] | 9.61 [9.43, 9.74] | none | n/a | n/a |
| C3 | 8.93 [8.81, 9.20] | 11.83 [11.66, 12.04] | 10.53 [10.37, 10.67] | 9.56 [9.33, 9.67] | 2.27 [2.07, 2.59] | 0.97 [0.77, 1.22] |
| C4 | 3.09 [2.90, 3.25] | 6.66 [6.49, 6.79] | 3.71 [3.50, 3.89] | 3.81 [3.68, 3.96] | 2.85 [2.63, 3.03] | -0.10 [-0.22, -0.02] |
| C5 | 7.47 [7.43, 7.52] | 7.96 [7.92, 8.01] | 7.84 [7.80, 7.89] | 7.77 [7.74, 7.81] | 0.19 [0.15, 0.23] | 0.07 [0.04, 0.11] |
| C6 | 11.47 [11.28, 11.82] | 18.67 [17.85, 20.61] | 16.73 [15.72, 17.07] | 11.83 [11.42, 12.26] | 6.83 [5.84, 8.74] | 4.90 [3.69, 5.37] |
| baseline | 9.01 [8.85, 9.23] | 9.81 [9.43, 10.07] | 9.24 [8.97, 9.53] | 9.25 [8.98, 9.52] | 0.56 [0.23, 0.94] | -0.01 [-0.13, 0.07] |
| chan_CDLB | 9.80 [9.54, 10.04] | 10.27 [10.14, 10.41] | 10.03 [9.81, 10.16] | 9.91 [9.74, 10.10] | 0.35 [0.20, 0.55] | 0.12 [0.03, 0.20] |
| chan_CDLD | 3.98 [3.87, 4.08] | 4.45 [4.35, 4.56] | 4.28 [4.20, 4.37] | 4.33 [4.25, 4.43] | 0.12 [0.07, 0.18] | -0.05 [-0.11, -0.01] |
| chan_TDLB | 10.69 [10.58, 10.79] | 11.15 [10.97, 11.30] | 10.87 [10.76, 11.02] | 10.84 [10.74, 10.98] | 0.31 [0.19, 0.42] | 0.03 [-0.02, 0.08] |
| chan_TDLC | 10.82 [10.69, 11.00] | 11.43 [11.24, 11.60] | 11.06 [10.89, 11.21] | 11.05 [10.88, 11.23] | 0.38 [0.21, 0.63] | 0.01 [-0.05, 0.07] |
| chan_TDLD | 8.11 [8.04, 8.16] | 8.65 [8.56, 8.72] | 8.47 [8.40, 8.57] | 8.28 [8.23, 8.35] | 0.36 [0.30, 0.43] | 0.19 [0.15, 0.25] |
| chan_TDLE | 7.42 [7.37, 7.47] | 7.88 [7.83, 7.92] | 7.75 [7.71, 7.79] | 7.61 [7.57, 7.63] | 0.27 [0.23, 0.32] | 0.14 [0.11, 0.18] |
| dmrs_0 | 9.53 [9.31, 9.69] | 9.89 [9.75, 10.05] | 9.70 [9.48, 9.89] | 9.79 [9.66, 9.98] | 0.10 [0.04, 0.19] | -0.10 [-0.25, -0.03] |
| dmrs_2 | 9.11 [8.90, 9.41] | 9.67 [9.48, 9.81] | 9.25 [8.97, 9.53] | none | n/a | n/a |
| dop_200 | 9.54 [9.24, 9.64] | 9.74 [9.65, 9.84] | 9.61 [9.47, 9.70] | 9.60 [9.48, 9.68] | 0.14 [0.09, 0.23] | 0.01 [-0.02, 0.04] |
| dop_50 | 9.17 [8.98, 9.31] | 9.42 [9.28, 9.65] | 9.23 [9.09, 9.38] | 9.24 [9.07, 9.40] | 0.18 [0.11, 0.35] | 0.00 [-0.05, 0.04] |
| dop_500 | 9.87 [9.75, 10.03] | 14.78 [13.82, 15.04] | 12.63 [11.96, 12.90] | 10.12 [9.93, 10.29] | 4.66 [3.66, 4.99] | 2.52 [1.81, 2.86] |
| ds_1000ns | 8.42 [8.30, 8.56] | 8.82 [8.67, 9.03] | 8.60 [8.43, 8.71] | 8.65 [8.49, 8.77] | 0.16 [0.08, 0.36] | -0.05 [-0.13, -0.01] |
| ds_100ns | 10.11 [9.83, 10.22] | 10.29 [10.14, 10.51] | 10.12 [9.92, 10.23] | 10.15 [10.00, 10.26] | 0.15 [0.08, 0.32] | -0.02 [-0.07, -0.01] |
| ds_30ns | 10.01 [9.74, 10.24] | 10.38 [10.12, 10.65] | 10.04 [9.77, 10.28] | 10.11 [9.83, 10.37] | 0.27 [0.13, 0.64] | -0.07 [-0.18, 0.00] |
| mod_QPSK | 2.99 [2.87, 3.34] | 3.42 [3.15, 3.72] | 3.24 [2.95, 3.58] | 3.93 [3.47, 4.11] | -0.51 [-0.83, -0.18] | -0.69 [-1.06, -0.28] |

- R3 gains clearly over R1-LMMSE only at 500 Hz with 16-QAM: dop_500, C3 and C6. In chan_CDLB, chan_TDLD, chan_TDLE and C5 the gain is 0.07 to 0.19 dB, with an interval above zero.
- R1-LMMSE is better than R3 in mod_QPSK, C4, chan_CDLD, dmrs_0, ds_1000ns, ds_100ns and ds_30ns, by 0.69 dB in mod_QPSK and 0.10 dB or less in the others. In the remaining scenarios the interval includes zero.
- mod_QPSK: R3 is also worse than R1-LS.
- dmrs_2, C1, C2 (AddPos 2): R3 never reaches 10% BLER.

### F2. SNR at 10% BLER (dB) of the selection rules

| Scenario | R3 alone | R5 (LS) | R5c (LS) | CRC (LS) | R5 (LMMSE) | R5c (LMMSE) | CRC (LMMSE) |
|---|---|---|---|---|---|---|---|
| C1 | none | 10.85 | 11.16 | 10.83 | 10.08 | 10.23 | 10.05 |
| C2 | none | 9.90 | 10.55 | 9.90 | 9.62 | 9.89 | 9.61 |
| C3 | 9.56 | 11.61 | 9.56 | 9.56 | 10.13 | 9.56 | 9.56 |
| C4 | 3.81 | 6.65 | 3.82 | 3.81 | 3.82 | 3.79 | 3.63 |
| C5 | 7.77 | 7.77 | 7.77 | 7.74 | 7.77 | 7.77 | 7.70 |
| C6 | 11.83 | 18.11 | 11.92 | 11.83 | 15.78 | 11.84 | 11.83 |
| baseline | 9.25 | 9.25 | 9.25 | 9.25 | 9.25 | 9.23 | 9.14 |
| chan_CDLB | 9.91 | 9.91 | 9.93 | 9.91 | 9.91 | 9.92 | 9.88 |
| chan_CDLD | 4.33 | 4.33 | 4.33 | 4.30 | 4.33 | 4.33 | 4.21 |
| chan_TDLB | 10.84 | 10.84 | 10.88 | 10.84 | 10.84 | 10.84 | 10.80 |
| chan_TDLC | 11.05 | 11.05 | 11.09 | 11.05 | 11.05 | 11.05 | 10.98 |
| chan_TDLD | 8.28 | 8.28 | 8.28 | 8.28 | 8.28 | 8.29 | 8.27 |
| chan_TDLE | 7.61 | 7.61 | 7.61 | 7.59 | 7.61 | 7.61 | 7.57 |
| dmrs_0 | 9.79 | 9.79 | 9.79 | 9.75 | 9.79 | 9.79 | 9.65 |
| dmrs_2 | none | 9.70 | 9.89 | 9.67 | 9.28 | 9.58 | 9.25 |
| dop_200 | 9.60 | 9.60 | 9.60 | 9.60 | 9.60 | 9.60 | 9.56 |
| dop_50 | 9.24 | 9.24 | 9.24 | 9.24 | 9.24 | 9.24 | 9.19 |
| dop_500 | 10.12 | 13.81 | 10.12 | 10.12 | 11.75 | 10.12 | 10.11 |
| ds_1000ns | 8.65 | 8.65 | 8.65 | 8.62 | 8.65 | 8.65 | 8.55 |
| ds_100ns | 10.15 | 10.15 | 10.16 | 10.14 | 10.15 | 10.15 | 10.12 |
| ds_30ns | 10.11 | 10.11 | 10.13 | 10.11 | 10.11 | 10.07 | 10.01 |
| mod_QPSK | 3.93 | 3.93 | 3.89 | 3.42 | 3.93 | 3.88 | 3.24 |

- **R5 (d <= 0.05) makes R3 worse at 500 Hz.** With LS fallback it loses 3.69 dB in dop_500, 6.27 dB in C6, 2.84 dB in C4 and 2.05 dB in C3. With LMMSE fallback it loses 1.63, 3.95, 0.02 and 0.57 dB.
- **R5c avoids this loss.** It stays within 0.1 dB of R3 in every scenario where R3 works.
- **Both help only when R3 fails because of AddPos 2.** There they follow R1. R5c (LS) is then 0.22 to 0.65 dB worse than R1-LS itself.
- Where R3 works, neither detector gains more than 0.05 dB over R3 alone. In mod_QPSK neither recovers the loss to R1.
- CRC-assisted selection is never worse than R3 or its R1 in any slot by construction, at the decoding cost measured in section 4.

#### Configuration-aware rules (decision of 18 December, offline, no new simulation)

- **G1**: R1 if DMRS AddPos is not 0 or 1, otherwise R3. **G1q**: the same, and R1 for QPSK.
- **G2**: G1, or estimated Doppler above 500 Hz, or estimated delay above 300 ns, from the per-slot LMMSE estimates. A NaN Doppler counts as inside.
- **H5**, **H5c**: G1, then R5 (0.05) or R5c on the slots that G1 passes to R3.

A positive gain means the rule needs less SNR. "n/a" means R3 has no crossing. In dmrs_2, C1 and C2 all five rules use R1 in every slot, so they equal R1 exactly.

**LS fallback: SNR at 10% BLER (dB) with 95% intervals**

| Scenario | G1 | G1q | G2 | H5 | H5c |
|---|---|---|---|---|---|
| C1 | 10.83 [10.66, 11.05] | 10.83 [10.66, 11.05] | 10.83 [10.66, 11.05] | 10.83 [10.66, 11.05] | 10.83 [10.66, 11.05] |
| C2 | 9.90 [9.77, 10.15] | 9.90 [9.77, 10.15] | 9.90 [9.77, 10.15] | 9.90 [9.77, 10.15] | 9.90 [9.77, 10.15] |
| C3 | 9.56 [9.33, 9.67] | 9.56 [9.33, 9.67] | 11.71 [11.48, 11.92] | 11.61 [11.40, 11.77] | 9.56 [9.33, 9.67] |
| C4 | 3.81 [3.68, 3.96] | 6.66 [6.49, 6.79] | 5.45 [5.32, 5.60] | 6.65 [6.48, 6.78] | 3.82 [3.70, 3.98] |
| C5 | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] |
| C6 | 11.83 [11.42, 12.26] | 11.83 [11.42, 12.26] | 16.31 [15.23, 16.66] | 18.11 [17.00, 18.66] | 11.92 [11.46, 12.41] |
| baseline | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] |
| chan_CDLB | 9.91 [9.74, 10.10] | 9.91 [9.74, 10.10] | 9.94 [9.76, 10.12] | 9.91 [9.74, 10.10] | 9.93 [9.75, 10.11] |
| chan_CDLD | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] |
| chan_TDLB | 10.84 [10.74, 10.98] | 10.84 [10.74, 10.98] | 10.98 [10.85, 11.12] | 10.84 [10.74, 10.98] | 10.88 [10.77, 11.03] |
| chan_TDLC | 11.05 [10.88, 11.23] | 11.05 [10.88, 11.23] | 11.24 [10.99, 11.51] | 11.05 [10.88, 11.23] | 11.09 [10.90, 11.28] |
| chan_TDLD | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] |
| chan_TDLE | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.64] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] |
| dmrs_0 | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.79 [9.65, 9.98] |
| dmrs_2 | 9.67 [9.48, 9.81] | 9.67 [9.48, 9.81] | 9.67 [9.48, 9.81] | 9.67 [9.48, 9.81] | 9.67 [9.48, 9.81] |
| dop_200 | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] |
| dop_50 | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] |
| dop_500 | 10.12 [9.93, 10.29] | 10.12 [9.93, 10.29] | 11.90 [11.76, 12.14] | 13.81 [13.39, 14.68] | 10.12 [9.93, 10.29] |
| ds_1000ns | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] | 8.74 [8.58, 8.89] | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] |
| ds_100ns | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.16 [10.01, 10.29] |
| ds_30ns | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.13 [9.85, 10.40] |
| mod_QPSK | 3.93 [3.47, 4.11] | 3.42 [3.15, 3.72] | 3.92 [3.47, 4.11] | 3.93 [3.47, 4.11] | 3.89 [3.46, 4.10] |

**LS fallback: gain over R3 alone (dB)**

| Scenario | G1 | G1q | G2 | H5 | H5c |
|---|---|---|---|---|---|
| C1 | n/a | n/a | n/a | n/a | n/a |
| C2 | n/a | n/a | n/a | n/a | n/a |
| C3 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -2.15 [-2.45, -1.91] | -2.05 [-2.32, -1.80] | 0.00 [0.00, 0.00] |
| C4 | 0.00 [0.00, 0.00] | -2.85 [-3.03, -2.63] | -1.64 [-1.84, -1.44] | -2.84 [-3.03, -2.62] | -0.02 [-0.04, 0.00] |
| C5 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [-0.01, 0.00] |
| C6 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -4.48 [-4.99, -3.12] | -6.27 [-6.91, -5.20] | -0.09 [-0.58, -0.02] |
| baseline | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| chan_CDLB | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -0.03 [-0.06, 0.00] | 0.00 [0.00, 0.00] | -0.02 [-0.05, 0.00] |
| chan_CDLD | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| chan_TDLB | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -0.14 [-0.22, -0.08] | 0.00 [0.00, 0.00] | -0.04 [-0.08, -0.02] |
| chan_TDLC | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -0.19 [-0.40, -0.09] | 0.00 [0.00, 0.00] | -0.03 [-0.08, -0.01] |
| chan_TDLD | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| chan_TDLE | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| dmrs_0 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.01] |
| dmrs_2 | n/a | n/a | n/a | n/a | n/a |
| dop_200 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [-0.01, 0.00] | 0.00 [0.00, 0.00] |
| dop_50 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| dop_500 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -1.78 [-2.08, -1.56] | -3.69 [-4.61, -3.22] | 0.00 [0.00, 0.00] |
| ds_1000ns | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -0.08 [-0.17, -0.04] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| ds_100ns | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -0.01 [-0.04, 0.00] |
| ds_30ns | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -0.02 [-0.07, 0.00] |
| mod_QPSK | 0.00 [0.00, 0.00] | 0.51 [0.18, 0.83] | 0.00 [0.00, 0.03] | 0.00 [0.00, 0.00] | 0.04 [0.00, 0.12] |

**LS fallback: gain over its own R1 (dB)**

| Scenario | G1 | G1q | G2 | H5 | H5c |
|---|---|---|---|---|---|
| C1 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| C2 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| C3 | 2.27 [2.07, 2.59] | 2.27 [2.07, 2.59] | 0.12 [0.06, 0.28] | 0.23 [0.12, 0.48] | 2.27 [2.07, 2.59] |
| C4 | 2.85 [2.63, 3.03] | 0.00 [0.00, 0.00] | 1.22 [1.00, 1.39] | 0.01 [0.00, 0.03] | 2.84 [2.62, 3.01] |
| C5 | 0.19 [0.15, 0.23] | 0.19 [0.15, 0.23] | 0.19 [0.15, 0.23] | 0.19 [0.15, 0.23] | 0.19 [0.15, 0.23] |
| C6 | 6.83 [5.84, 8.74] | 6.83 [5.84, 8.74] | 2.36 [1.55, 4.92] | 0.56 [0.10, 2.50] | 6.74 [5.75, 8.64] |
| baseline | 0.56 [0.23, 0.94] | 0.56 [0.23, 0.94] | 0.56 [0.23, 0.94] | 0.56 [0.23, 0.94] | 0.56 [0.23, 0.94] |
| chan_CDLB | 0.35 [0.20, 0.55] | 0.35 [0.20, 0.55] | 0.33 [0.19, 0.52] | 0.35 [0.20, 0.55] | 0.34 [0.19, 0.53] |
| chan_CDLD | 0.12 [0.07, 0.18] | 0.12 [0.07, 0.18] | 0.12 [0.07, 0.18] | 0.12 [0.07, 0.18] | 0.12 [0.07, 0.18] |
| chan_TDLB | 0.31 [0.19, 0.42] | 0.31 [0.19, 0.42] | 0.17 [0.09, 0.26] | 0.31 [0.19, 0.42] | 0.27 [0.16, 0.38] |
| chan_TDLC | 0.38 [0.21, 0.63] | 0.38 [0.21, 0.63] | 0.19 [0.07, 0.39] | 0.38 [0.21, 0.63] | 0.35 [0.18, 0.61] |
| chan_TDLD | 0.36 [0.30, 0.43] | 0.36 [0.30, 0.43] | 0.36 [0.30, 0.43] | 0.36 [0.30, 0.43] | 0.36 [0.30, 0.43] |
| chan_TDLE | 0.27 [0.23, 0.32] | 0.27 [0.23, 0.32] | 0.27 [0.23, 0.32] | 0.27 [0.23, 0.32] | 0.27 [0.23, 0.32] |
| dmrs_0 | 0.10 [0.04, 0.19] | 0.10 [0.04, 0.19] | 0.10 [0.04, 0.19] | 0.10 [0.04, 0.19] | 0.10 [0.04, 0.20] |
| dmrs_2 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| dop_200 | 0.14 [0.09, 0.23] | 0.14 [0.09, 0.23] | 0.14 [0.09, 0.23] | 0.14 [0.09, 0.23] | 0.14 [0.09, 0.23] |
| dop_50 | 0.18 [0.11, 0.35] | 0.18 [0.11, 0.35] | 0.18 [0.11, 0.35] | 0.18 [0.11, 0.35] | 0.18 [0.11, 0.35] |
| dop_500 | 4.66 [3.66, 4.99] | 4.66 [3.66, 4.99] | 2.88 [1.85, 3.18] | 0.97 [0.13, 1.49] | 4.66 [3.66, 4.99] |
| ds_1000ns | 0.16 [0.08, 0.36] | 0.16 [0.08, 0.36] | 0.08 [0.03, 0.21] | 0.16 [0.08, 0.36] | 0.16 [0.08, 0.36] |
| ds_100ns | 0.15 [0.08, 0.32] | 0.15 [0.08, 0.32] | 0.15 [0.08, 0.32] | 0.15 [0.08, 0.32] | 0.13 [0.07, 0.30] |
| ds_30ns | 0.27 [0.13, 0.64] | 0.27 [0.13, 0.64] | 0.27 [0.13, 0.64] | 0.27 [0.13, 0.64] | 0.25 [0.12, 0.60] |
| mod_QPSK | -0.51 [-0.83, -0.18] | 0.00 [0.00, 0.00] | -0.51 [-0.82, -0.18] | -0.51 [-0.83, -0.18] | -0.47 [-0.80, -0.17] |

**LMMSE fallback: SNR at 10% BLER (dB) with 95% intervals**

| Scenario | G1 | G1q | G2 | H5 | H5c |
|---|---|---|---|---|---|
| C1 | 10.05 [9.86, 10.21] | 10.05 [9.86, 10.21] | 10.05 [9.86, 10.21] | 10.05 [9.86, 10.21] | 10.05 [9.86, 10.21] |
| C2 | 9.61 [9.43, 9.74] | 9.61 [9.43, 9.74] | 9.61 [9.43, 9.74] | 9.61 [9.43, 9.74] | 9.61 [9.43, 9.74] |
| C3 | 9.56 [9.33, 9.67] | 9.56 [9.33, 9.67] | 10.36 [10.22, 10.55] | 10.13 [9.94, 10.31] | 9.56 [9.33, 9.67] |
| C4 | 3.81 [3.68, 3.96] | 3.71 [3.50, 3.89] | 3.76 [3.59, 3.94] | 3.82 [3.69, 4.00] | 3.79 [3.66, 3.95] |
| C5 | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.80] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] |
| C6 | 11.83 [11.42, 12.26] | 11.83 [11.42, 12.26] | 14.50 [13.99, 15.13] | 15.78 [14.96, 16.76] | 11.84 [11.42, 12.26] |
| baseline | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.23 [8.97, 9.50] |
| chan_CDLB | 9.91 [9.74, 10.10] | 9.91 [9.74, 10.10] | 9.93 [9.75, 10.11] | 9.91 [9.74, 10.10] | 9.92 [9.75, 10.10] |
| chan_CDLD | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] |
| chan_TDLB | 10.84 [10.74, 10.98] | 10.84 [10.74, 10.98] | 10.86 [10.76, 11.01] | 10.84 [10.74, 10.98] | 10.84 [10.74, 10.99] |
| chan_TDLC | 11.05 [10.88, 11.23] | 11.05 [10.88, 11.23] | 11.07 [10.89, 11.21] | 11.05 [10.88, 11.23] | 11.05 [10.88, 11.21] |
| chan_TDLD | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.29 [8.23, 8.35] |
| chan_TDLE | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] |
| dmrs_0 | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.79 [9.65, 9.98] |
| dmrs_2 | 9.25 [8.97, 9.53] | 9.25 [8.97, 9.53] | 9.25 [8.97, 9.53] | 9.25 [8.97, 9.53] | 9.25 [8.97, 9.53] |
| dop_200 | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.49, 9.68] |
| dop_50 | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.08, 9.41] |
| dop_500 | 10.12 [9.93, 10.29] | 10.12 [9.93, 10.29] | 10.79 [10.41, 11.15] | 11.75 [11.47, 12.05] | 10.12 [9.93, 10.29] |
| ds_1000ns | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] | 8.62 [8.45, 8.74] | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] |
| ds_100ns | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] |
| ds_30ns | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.07 [9.80, 10.33] |
| mod_QPSK | 3.93 [3.47, 4.11] | 3.24 [2.95, 3.58] | 3.92 [3.47, 4.11] | 3.93 [3.47, 4.11] | 3.88 [3.46, 4.09] |

**LMMSE fallback: gain over R3 alone (dB)**

| Scenario | G1 | G1q | G2 | H5 | H5c |
|---|---|---|---|---|---|
| C1 | n/a | n/a | n/a | n/a | n/a |
| C2 | n/a | n/a | n/a | n/a | n/a |
| C3 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -0.80 [-1.08, -0.63] | -0.57 [-0.84, -0.36] | 0.00 [0.00, 0.00] |
| C4 | 0.00 [0.00, 0.00] | 0.10 [0.02, 0.22] | 0.05 [0.00, 0.12] | -0.02 [-0.05, 0.00] | 0.02 [0.00, 0.04] |
| C5 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.01] | 0.00 [0.00, 0.00] | 0.00 [-0.01, 0.00] |
| C6 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -2.67 [-3.45, -2.00] | -3.95 [-5.07, -3.10] | -0.01 [-0.04, 0.00] |
| baseline | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.02 [0.00, 0.06] |
| chan_CDLB | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -0.02 [-0.05, 0.00] | 0.00 [0.00, 0.00] | -0.01 [-0.03, 0.00] |
| chan_CDLD | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| chan_TDLB | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -0.02 [-0.05, 0.02] | 0.00 [0.00, 0.00] | 0.00 [-0.03, 0.02] |
| chan_TDLC | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -0.01 [-0.07, 0.04] | 0.00 [0.00, 0.00] | 0.00 [-0.03, 0.03] |
| chan_TDLD | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [-0.01, 0.00] |
| chan_TDLE | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| dmrs_0 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.01] |
| dmrs_2 | n/a | n/a | n/a | n/a | n/a |
| dop_200 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [-0.01, 0.00] |
| dop_50 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [-0.01, 0.00] |
| dop_500 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | -0.68 [-1.11, -0.30] | -1.63 [-1.96, -1.30] | 0.00 [-0.01, 0.00] |
| ds_1000ns | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.03 [-0.01, 0.10] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| ds_100ns | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| ds_30ns | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.04 [0.00, 0.11] |
| mod_QPSK | 0.00 [0.00, 0.00] | 0.69 [0.28, 1.06] | 0.00 [0.00, 0.03] | 0.00 [0.00, 0.00] | 0.05 [0.00, 0.14] |

**LMMSE fallback: gain over its own R1 (dB)**

| Scenario | G1 | G1q | G2 | H5 | H5c |
|---|---|---|---|---|---|
| C1 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| C2 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| C3 | 0.97 [0.77, 1.22] | 0.97 [0.77, 1.22] | 0.17 [0.09, 0.26] | 0.40 [0.23, 0.66] | 0.97 [0.77, 1.22] |
| C4 | -0.10 [-0.22, -0.02] | 0.00 [0.00, 0.00] | -0.05 [-0.13, 0.01] | -0.11 [-0.24, -0.04] | -0.08 [-0.19, -0.01] |
| C5 | 0.07 [0.04, 0.11] | 0.07 [0.04, 0.11] | 0.07 [0.04, 0.11] | 0.07 [0.04, 0.11] | 0.07 [0.04, 0.10] |
| C6 | 4.90 [3.69, 5.37] | 4.90 [3.69, 5.37] | 2.23 [0.91, 2.78] | 0.95 [0.07, 1.68] | 4.89 [3.68, 5.37] |
| baseline | -0.01 [-0.13, 0.07] | -0.01 [-0.13, 0.07] | -0.01 [-0.13, 0.07] | -0.01 [-0.13, 0.07] | 0.01 [-0.08, 0.10] |
| chan_CDLB | 0.12 [0.03, 0.20] | 0.12 [0.03, 0.20] | 0.10 [0.02, 0.17] | 0.12 [0.03, 0.20] | 0.11 [0.03, 0.18] |
| chan_CDLD | -0.05 [-0.11, -0.01] | -0.05 [-0.11, -0.01] | -0.05 [-0.11, -0.01] | -0.05 [-0.11, -0.01] | -0.05 [-0.11, -0.01] |
| chan_TDLB | 0.03 [-0.02, 0.08] | 0.03 [-0.02, 0.08] | 0.01 [-0.02, 0.05] | 0.03 [-0.02, 0.08] | 0.03 [-0.01, 0.08] |
| chan_TDLC | 0.01 [-0.05, 0.07] | 0.01 [-0.05, 0.07] | -0.01 [-0.03, 0.03] | 0.01 [-0.05, 0.07] | 0.01 [-0.04, 0.06] |
| chan_TDLD | 0.19 [0.15, 0.25] | 0.19 [0.15, 0.25] | 0.19 [0.15, 0.25] | 0.19 [0.15, 0.25] | 0.19 [0.14, 0.25] |
| chan_TDLE | 0.14 [0.11, 0.18] | 0.14 [0.11, 0.18] | 0.14 [0.11, 0.18] | 0.14 [0.11, 0.18] | 0.14 [0.11, 0.18] |
| dmrs_0 | -0.10 [-0.25, -0.03] | -0.10 [-0.25, -0.03] | -0.10 [-0.25, -0.03] | -0.10 [-0.25, -0.03] | -0.10 [-0.25, -0.03] |
| dmrs_2 | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| dop_200 | 0.01 [-0.02, 0.04] | 0.01 [-0.02, 0.04] | 0.01 [-0.02, 0.04] | 0.01 [-0.02, 0.04] | 0.01 [-0.03, 0.04] |
| dop_50 | 0.00 [-0.05, 0.04] | 0.00 [-0.05, 0.04] | 0.00 [-0.05, 0.04] | 0.00 [-0.05, 0.04] | -0.01 [-0.05, 0.04] |
| dop_500 | 2.52 [1.81, 2.86] | 2.52 [1.81, 2.86] | 1.84 [1.08, 2.35] | 0.88 [0.27, 1.24] | 2.51 [1.81, 2.86] |
| ds_1000ns | -0.05 [-0.13, -0.01] | -0.05 [-0.13, -0.01] | -0.02 [-0.06, 0.01] | -0.05 [-0.13, -0.01] | -0.05 [-0.13, -0.01] |
| ds_100ns | -0.02 [-0.07, -0.01] | -0.02 [-0.07, -0.01] | -0.02 [-0.07, -0.01] | -0.02 [-0.07, -0.01] | -0.02 [-0.07, -0.01] |
| ds_30ns | -0.07 [-0.18, 0.00] | -0.07 [-0.18, 0.00] | -0.07 [-0.18, 0.00] | -0.07 [-0.18, 0.00] | -0.03 [-0.11, 0.02] |
| mod_QPSK | -0.69 [-1.06, -0.28] | 0.00 [0.00, 0.00] | -0.68 [-1.06, -0.28] | -0.69 [-1.06, -0.28] | -0.64 [-1.04, -0.26] |

- **G1 is the simplest rule and none of G2, H5 and H5c beats it by more than about 0.05 dB in any scenario.** It equals R3 wherever R3 works and equals R1 with AddPos 2.
- **G1q** removes the QPSK loss in mod_QPSK (0.51 dB with LS, 0.69 dB with LMMSE). In C4 (QPSK + 500 Hz) it gains 0.10 dB with LMMSE fallback but loses 2.85 dB with LS fallback.
- **G2 is worse than G1 at 500 Hz with 16-QAM.** With LS fallback it loses 1.78 dB (dop_500), 4.48 dB (C6) and 2.15 dB (C3); in C4 it loses 1.64 dB. With LMMSE fallback it loses 0.68, 2.67 and 0.80 dB, and gains 0.05 dB in C4.
- **H5** keeps the 500 Hz loss of R5. **H5c** stays within 0.09 dB of R3 wherever R3 works, so after G1 the confidence vote adds at most 0.05 dB.
- In this campaign G1 is tested by one kind of out-of-envelope configuration only: AddPos 2.
- Whether QPSK was in the training set is not known here. If it was, G1q is a rule chosen from these results, not from the training envelope.

### F3. At each detector's operating point: rollback / harmful rollback / false trust (% of slots)

Harmful rollback: R1 was chosen and failed while R3 passed. False trust: R3 was chosen and failed while R1 passed.

| Scenario | R5 (LS) | R5c (LS) | R5 (LMMSE) | R5c (LMMSE) |
|---|---|---|---|---|
| C1 | 11 dB: 94.0 / 0.0 / 0.1 | 11 dB: 97.3 / 0.0 / 1.8 | 10 dB: 95.0 / 0.0 / 0.2 | 10 dB: 98.6 / 0.0 / 1.1 |
| C2 | 10 dB: 89.5 / 0.0 / 0.0 | 10.5 dB: 96.2 / 0.0 / 2.0 | 9.5 dB: 92.3 / 0.0 / 0.1 | 10 dB: 96.7 / 0.0 / 1.8 |
| C3 | 11.5 dB: 20.1 / 8.4 / 0.0 | 9.5 dB: 1.2 / 0.0 / 0.0 | 10 dB: 12.0 / 3.9 / 0.0 | 9.5 dB: 1.5 / 0.0 / 0.0 |
| C4 | 6.5 dB: 11.6 / 9.3 / 0.0 | 4 dB: 7.4 / 0.1 / 0.0 | 4 dB: 5.2 / 0.1 / 0.9 | 4 dB: 10.8 / 0.0 / 0.7 |
| C5 | 8 dB: 0.0 / 0.0 / 0.4 | 8 dB: 0.2 / 0.1 / 0.4 | 8 dB: 0.0 / 0.0 / 1.2 | 8 dB: 0.8 / 0.1 / 1.2 |
| C6 | 18 dB: 13.7 / 9.2 / 0.0 | 12 dB: 4.0 / 0.2 / 0.0 | 16 dB: 12.6 / 7.6 / 0.0 | 12 dB: 22.6 / 0.0 / 0.0 |
| baseline | 9.5 dB: 2.6 / 0.0 / 0.0 | 9.5 dB: 6.2 / 0.0 / 0.0 | 9.5 dB: 1.8 / 0.0 / 0.3 | 9 dB: 9.0 / 0.0 / 0.6 |
| chan_CDLB | 10 dB: 3.5 / 0.0 / 0.0 | 10 dB: 6.0 / 0.1 / 0.0 | 10 dB: 2.3 / 0.0 / 0.1 | 10 dB: 7.6 / 0.1 / 0.1 |
| chan_CDLD | 4.5 dB: 0.1 / 0.0 / 0.4 | 4.5 dB: 0.1 / 0.0 / 0.4 | 4.5 dB: 0.1 / 0.0 / 1.2 | 4.5 dB: 0.4 / 0.0 / 1.2 |
| chan_TDLB | 11 dB: 3.1 / 0.0 / 0.1 | 11 dB: 6.2 / 0.4 / 0.1 | 11 dB: 2.7 / 0.0 / 0.4 | 11 dB: 9.1 / 0.1 / 0.2 |
| chan_TDLC | 11 dB: 3.8 / 0.0 / 0.0 | 11 dB: 5.3 / 0.1 / 0.0 | 11 dB: 2.9 / 0.0 / 0.4 | 11 dB: 9.7 / 0.1 / 0.3 |
| chan_TDLD | 8.5 dB: 0.1 / 0.0 / 0.1 | 8.5 dB: 0.6 / 0.0 / 0.1 | 8.5 dB: 0.1 / 0.0 / 0.2 | 8.5 dB: 1.0 / 0.1 / 0.2 |
| chan_TDLE | 7.5 dB: 0.0 / 0.0 / 0.5 | 7.5 dB: 0.1 / 0.0 / 0.5 | 7.5 dB: 0.0 / 0.0 / 1.5 | 7.5 dB: 0.4 / 0.0 / 1.5 |
| dmrs_0 | 10 dB: 4.2 / 0.0 / 0.1 | 10 dB: 27.5 / 0.0 / 0.1 | 10 dB: 1.9 / 0.0 / 0.4 | 10 dB: 33.3 / 0.0 / 0.4 |
| dmrs_2 | 9.5 dB: 94.5 / 0.0 / 0.1 | 10 dB: 97.7 / 0.0 / 1.4 | 9.5 dB: 94.5 / 0.0 / 0.1 | 9.5 dB: 97.5 / 0.0 / 1.7 |
| dop_200 | 9.5 dB: 4.8 / 0.0 / 0.0 | 9.5 dB: 4.7 / 0.0 / 0.0 | 9.5 dB: 2.5 / 0.0 / 0.4 | 9.5 dB: 6.8 / 0.1 / 0.4 |
| dop_50 | 9 dB: 5.1 / 0.0 / 0.0 | 9 dB: 4.3 / 0.0 / 0.0 | 9 dB: 2.8 / 0.0 / 0.4 | 9 dB: 7.9 / 0.1 / 0.4 |
| dop_500 | 14 dB: 16.0 / 8.5 / 0.0 | 10 dB: 2.1 / 0.0 / 0.0 | 12 dB: 10.3 / 5.9 / 0.0 | 10 dB: 2.9 / 0.0 / 0.1 |
| ds_1000ns | 8.5 dB: 3.6 / 0.0 / 0.3 | 8.5 dB: 2.9 / 0.0 / 0.3 | 8.5 dB: 2.8 / 0.0 / 0.9 | 8.5 dB: 3.0 / 0.0 / 0.9 |
| ds_100ns | 10 dB: 6.2 / 0.0 / 0.0 | 10 dB: 21.2 / 0.1 / 0.0 | 10 dB: 3.4 / 0.0 / 0.2 | 10 dB: 31.8 / 0.0 / 0.2 |
| ds_30ns | 10 dB: 5.5 / 0.0 / 0.0 | 10 dB: 28.0 / 0.1 / 0.0 | 10 dB: 3.2 / 0.0 / 0.4 | 10 dB: 40.1 / 0.0 / 0.2 |
| mod_QPSK | 4 dB: 2.1 / 0.0 / 1.4 | 4 dB: 8.8 / 0.0 / 1.2 | 4 dB: 2.3 / 0.0 / 1.7 | 4 dB: 12.8 / 0.0 / 1.5 |

Configuration-aware rules, same format:

**LS fallback**

| Scenario | G1 | G1q | G2 | H5 | H5c |
|---|---|---|---|---|---|
| C1 | 11 dB: 100.0 / 0.0 / 0.0 | 11 dB: 100.0 / 0.0 / 0.0 | 11 dB: 100.0 / 0.0 / 0.0 | 11 dB: 100.0 / 0.0 / 0.0 | 11 dB: 100.0 / 0.0 / 0.0 |
| C2 | 10 dB: 100.0 / 0.0 / 0.0 | 10 dB: 100.0 / 0.0 / 0.0 | 10 dB: 100.0 / 0.0 / 0.0 | 10 dB: 100.0 / 0.0 / 0.0 | 10 dB: 100.0 / 0.0 / 0.0 |
| C3 | 9.5 dB: 0.0 / 0.0 / 0.0 | 9.5 dB: 0.0 / 0.0 / 0.0 | 11.5 dB: 74.2 / 9.0 / 0.0 | 11.5 dB: 20.1 / 8.4 / 0.0 | 9.5 dB: 1.2 / 0.0 / 0.0 |
| C4 | 4 dB: 0.0 / 0.0 / 0.0 | 6.5 dB: 100.0 / 9.4 / 0.0 | 5.5 dB: 41.4 / 6.5 / 0.0 | 6.5 dB: 11.6 / 9.3 / 0.0 | 4 dB: 7.4 / 0.1 / 0.0 |
| C5 | 8 dB: 0.0 / 0.0 / 0.4 | 8 dB: 0.0 / 0.0 / 0.4 | 8 dB: 0.2 / 0.0 / 0.4 | 8 dB: 0.0 / 0.0 / 0.4 | 8 dB: 0.2 / 0.1 / 0.4 |
| C6 | 12 dB: 0.0 / 0.0 / 0.0 | 12 dB: 0.0 / 0.0 / 0.0 | 16.5 dB: 52.8 / 7.5 / 0.0 | 18 dB: 13.7 / 9.2 / 0.0 | 12 dB: 4.0 / 0.2 / 0.0 |
| baseline | 9.5 dB: 0.0 / 0.0 / 0.0 | 9.5 dB: 0.0 / 0.0 / 0.0 | 9.5 dB: 0.0 / 0.0 / 0.0 | 9.5 dB: 2.6 / 0.0 / 0.0 | 9.5 dB: 6.2 / 0.0 / 0.0 |
| chan_CDLB | 10 dB: 0.0 / 0.0 / 0.0 | 10 dB: 0.0 / 0.0 / 0.0 | 10 dB: 1.6 / 0.1 / 0.0 | 10 dB: 3.5 / 0.0 / 0.0 | 10 dB: 6.0 / 0.1 / 0.0 |
| chan_CDLD | 4.5 dB: 0.0 / 0.0 / 0.4 | 4.5 dB: 0.0 / 0.0 / 0.4 | 4.5 dB: 0.0 / 0.0 / 0.4 | 4.5 dB: 0.1 / 0.0 / 0.4 | 4.5 dB: 0.1 / 0.0 / 0.4 |
| chan_TDLB | 11 dB: 0.0 / 0.0 / 0.1 | 11 dB: 0.0 / 0.0 / 0.1 | 11 dB: 15.6 / 1.2 / 0.0 | 11 dB: 3.1 / 0.0 / 0.1 | 11 dB: 6.2 / 0.4 / 0.1 |
| chan_TDLC | 11 dB: 0.0 / 0.0 / 0.0 | 11 dB: 0.0 / 0.0 / 0.0 | 11 dB: 24.4 / 1.1 / 0.0 | 11 dB: 3.8 / 0.0 / 0.0 | 11 dB: 5.3 / 0.1 / 0.0 |
| chan_TDLD | 8.5 dB: 0.0 / 0.0 / 0.1 | 8.5 dB: 0.0 / 0.0 / 0.1 | 8.5 dB: 0.0 / 0.0 / 0.1 | 8.5 dB: 0.1 / 0.0 / 0.1 | 8.5 dB: 0.6 / 0.0 / 0.1 |
| chan_TDLE | 7.5 dB: 0.0 / 0.0 / 0.5 | 7.5 dB: 0.0 / 0.0 / 0.5 | 7.5 dB: 0.3 / 0.1 / 0.5 | 7.5 dB: 0.0 / 0.0 / 0.5 | 7.5 dB: 0.1 / 0.0 / 0.5 |
| dmrs_0 | 10 dB: 0.0 / 0.0 / 0.1 | 10 dB: 0.0 / 0.0 / 0.1 | 10 dB: 0.1 / 0.0 / 0.1 | 10 dB: 4.2 / 0.0 / 0.1 | 10 dB: 27.5 / 0.0 / 0.1 |
| dmrs_2 | 9.5 dB: 100.0 / 0.0 / 0.0 | 9.5 dB: 100.0 / 0.0 / 0.0 | 9.5 dB: 100.0 / 0.0 / 0.0 | 9.5 dB: 100.0 / 0.0 / 0.0 | 9.5 dB: 100.0 / 0.0 / 0.0 |
| dop_200 | 9.5 dB: 0.0 / 0.0 / 0.0 | 9.5 dB: 0.0 / 0.0 / 0.0 | 9.5 dB: 0.0 / 0.0 / 0.0 | 9.5 dB: 4.8 / 0.0 / 0.0 | 9.5 dB: 4.7 / 0.0 / 0.0 |
| dop_50 | 9 dB: 0.0 / 0.0 / 0.0 | 9 dB: 0.0 / 0.0 / 0.0 | 9 dB: 0.0 / 0.0 / 0.0 | 9 dB: 5.1 / 0.0 / 0.0 | 9 dB: 4.3 / 0.0 / 0.0 |
| dop_500 | 10 dB: 0.0 / 0.0 / 0.0 | 10 dB: 0.0 / 0.0 / 0.0 | 12 dB: 30.0 / 6.4 / 0.0 | 14 dB: 16.0 / 8.5 / 0.0 | 10 dB: 2.1 / 0.0 / 0.0 |
| ds_1000ns | 8.5 dB: 0.0 / 0.0 / 0.3 | 8.5 dB: 0.0 / 0.0 / 0.3 | 8.5 dB: 65.1 / 0.8 / 0.1 | 8.5 dB: 3.6 / 0.0 / 0.3 | 8.5 dB: 2.9 / 0.0 / 0.3 |
| ds_100ns | 10 dB: 0.0 / 0.0 / 0.0 | 10 dB: 0.0 / 0.0 / 0.0 | 10 dB: 0.1 / 0.0 / 0.0 | 10 dB: 6.2 / 0.0 / 0.0 | 10 dB: 21.2 / 0.1 / 0.0 |
| ds_30ns | 10 dB: 0.0 / 0.0 / 0.0 | 10 dB: 0.0 / 0.0 / 0.0 | 10 dB: 0.2 / 0.0 / 0.0 | 10 dB: 5.5 / 0.0 / 0.0 | 10 dB: 28.0 / 0.1 / 0.0 |
| mod_QPSK | 4 dB: 0.0 / 0.0 / 1.4 | 3.5 dB: 100.0 / 0.0 / 0.0 | 4 dB: 0.9 / 0.0 / 1.4 | 4 dB: 2.1 / 0.0 / 1.4 | 4 dB: 8.8 / 0.0 / 1.2 |

**LMMSE fallback**

| Scenario | G1 | G1q | G2 | H5 | H5c |
|---|---|---|---|---|---|
| C1 | 10 dB: 100.0 / 0.0 / 0.0 | 10 dB: 100.0 / 0.0 / 0.0 | 10 dB: 100.0 / 0.0 / 0.0 | 10 dB: 100.0 / 0.0 / 0.0 | 10 dB: 100.0 / 0.0 / 0.0 |
| C2 | 9.5 dB: 100.0 / 0.0 / 0.0 | 9.5 dB: 100.0 / 0.0 / 0.0 | 9.5 dB: 100.0 / 0.0 / 0.0 | 9.5 dB: 100.0 / 0.0 / 0.0 | 9.5 dB: 100.0 / 0.0 / 0.0 |
| C3 | 9.5 dB: 0.0 / 0.0 / 0.0 | 9.5 dB: 0.0 / 0.0 / 0.0 | 10.5 dB: 73.6 / 4.0 / 0.0 | 10 dB: 12.0 / 3.9 / 0.0 | 9.5 dB: 1.5 / 0.0 / 0.0 |
| C4 | 4 dB: 0.0 / 0.0 / 0.9 | 3.5 dB: 100.0 / 0.4 / 0.0 | 4 dB: 47.5 / 0.3 / 0.4 | 4 dB: 5.2 / 0.1 / 0.9 | 4 dB: 10.8 / 0.0 / 0.7 |
| C5 | 8 dB: 0.0 / 0.0 / 1.2 | 8 dB: 0.0 / 0.0 / 1.2 | 8 dB: 0.2 / 0.0 / 1.1 | 8 dB: 0.0 / 0.0 / 1.2 | 8 dB: 0.8 / 0.1 / 1.2 |
| C6 | 12 dB: 0.0 / 0.0 / 0.0 | 12 dB: 0.0 / 0.0 / 0.0 | 14.5 dB: 50.5 / 5.3 / 0.1 | 16 dB: 12.6 / 7.6 / 0.0 | 12 dB: 22.6 / 0.0 / 0.0 |
| baseline | 9.5 dB: 0.0 / 0.0 / 0.3 | 9.5 dB: 0.0 / 0.0 / 0.3 | 9.5 dB: 0.0 / 0.0 / 0.3 | 9.5 dB: 1.8 / 0.0 / 0.3 | 9 dB: 9.0 / 0.0 / 0.6 |
| chan_CDLB | 10 dB: 0.0 / 0.0 / 0.1 | 10 dB: 0.0 / 0.0 / 0.1 | 10 dB: 1.6 / 0.1 / 0.1 | 10 dB: 2.3 / 0.0 / 0.1 | 10 dB: 7.6 / 0.1 / 0.1 |
| chan_CDLD | 4.5 dB: 0.0 / 0.0 / 1.2 | 4.5 dB: 0.0 / 0.0 / 1.2 | 4.5 dB: 0.0 / 0.0 / 1.2 | 4.5 dB: 0.1 / 0.0 / 1.2 | 4.5 dB: 0.4 / 0.0 / 1.2 |
| chan_TDLB | 11 dB: 0.0 / 0.0 / 0.4 | 11 dB: 0.0 / 0.0 / 0.4 | 11 dB: 15.6 / 0.4 / 0.1 | 11 dB: 2.7 / 0.0 / 0.4 | 11 dB: 9.1 / 0.1 / 0.2 |
| chan_TDLC | 11 dB: 0.0 / 0.0 / 0.4 | 11 dB: 0.0 / 0.0 / 0.4 | 11 dB: 24.4 / 0.4 / 0.1 | 11 dB: 2.9 / 0.0 / 0.4 | 11 dB: 9.7 / 0.1 / 0.3 |
| chan_TDLD | 8.5 dB: 0.0 / 0.0 / 0.2 | 8.5 dB: 0.0 / 0.0 / 0.2 | 8.5 dB: 0.0 / 0.0 / 0.2 | 8.5 dB: 0.1 / 0.0 / 0.2 | 8.5 dB: 1.0 / 0.1 / 0.2 |
| chan_TDLE | 7.5 dB: 0.0 / 0.0 / 1.5 | 7.5 dB: 0.0 / 0.0 / 1.5 | 7.5 dB: 0.3 / 0.0 / 1.5 | 7.5 dB: 0.0 / 0.0 / 1.5 | 7.5 dB: 0.4 / 0.0 / 1.5 |
| dmrs_0 | 10 dB: 0.0 / 0.0 / 0.4 | 10 dB: 0.0 / 0.0 / 0.4 | 10 dB: 0.1 / 0.0 / 0.4 | 10 dB: 1.9 / 0.0 / 0.4 | 10 dB: 33.3 / 0.0 / 0.4 |
| dmrs_2 | 9 dB: 100.0 / 0.0 / 0.0 | 9 dB: 100.0 / 0.0 / 0.0 | 9 dB: 100.0 / 0.0 / 0.0 | 9 dB: 100.0 / 0.0 / 0.0 | 9 dB: 100.0 / 0.0 / 0.0 |
| dop_200 | 9.5 dB: 0.0 / 0.0 / 0.4 | 9.5 dB: 0.0 / 0.0 / 0.4 | 9.5 dB: 0.0 / 0.0 / 0.4 | 9.5 dB: 2.5 / 0.0 / 0.4 | 9.5 dB: 6.8 / 0.1 / 0.4 |
| dop_50 | 9 dB: 0.0 / 0.0 / 0.4 | 9 dB: 0.0 / 0.0 / 0.4 | 9 dB: 0.0 / 0.0 / 0.4 | 9 dB: 2.8 / 0.0 / 0.4 | 9 dB: 7.9 / 0.1 / 0.4 |
| dop_500 | 10 dB: 0.0 / 0.0 / 0.1 | 10 dB: 0.0 / 0.0 / 0.1 | 11 dB: 31.4 / 2.6 / 0.0 | 12 dB: 10.3 / 5.9 / 0.0 | 10 dB: 2.9 / 0.0 / 0.1 |
| ds_1000ns | 8.5 dB: 0.0 / 0.0 / 0.9 | 8.5 dB: 0.0 / 0.0 / 0.9 | 8.5 dB: 65.1 / 0.4 / 0.2 | 8.5 dB: 2.8 / 0.0 / 0.9 | 8.5 dB: 3.0 / 0.0 / 0.9 |
| ds_100ns | 10 dB: 0.0 / 0.0 / 0.2 | 10 dB: 0.0 / 0.0 / 0.2 | 10 dB: 0.1 / 0.0 / 0.2 | 10 dB: 3.4 / 0.0 / 0.2 | 10 dB: 31.8 / 0.0 / 0.2 |
| ds_30ns | 10 dB: 0.0 / 0.0 / 0.4 | 10 dB: 0.0 / 0.0 / 0.4 | 10 dB: 0.2 / 0.0 / 0.4 | 10 dB: 3.2 / 0.0 / 0.4 | 10 dB: 40.1 / 0.0 / 0.2 |
| mod_QPSK | 4 dB: 0.0 / 0.0 / 1.7 | 3 dB: 100.0 / 0.0 / 0.0 | 4 dB: 0.9 / 0.0 / 1.7 | 4 dB: 2.3 / 0.0 / 1.7 | 4 dB: 12.8 / 0.0 / 1.5 |

### F4. How often the G2 channel tests trigger (% of slots)

At the operating point of G2 (LS), and the range over all simulated SNRs. "Either" excludes the AddPos gate. Values at every SNR: `summary_g2_tests.csv`.

| Scenario | SNR | Doppler > 500 Hz | Delay > 300 ns | Either | Doppler, range | Delay, range |
|---|---|---|---|---|---|---|
| C1 | 11 dB | 41.2 | 0.0 | 41.2 | 36.7 to 48.4 | 0.0 to 0.0 |
| C2 | 10 dB | 0.0 | 0.0 | 0.0 | 0.0 to 0.0 | 0.0 to 0.1 |
| C3 | 11.5 dB | 52.0 | 70.3 | 74.2 | 50.2 to 57.0 | 63.2 to 72.7 |
| C4 | 5.5 dB | 41.4 | 0.1 | 41.4 | 33.7 to 57.5 | 0.0 to 1.9 |
| C5 | 8 dB | 0.0 | 0.2 | 0.2 | 0.0 to 0.0 | 0.0 to 0.2 |
| C6 | 16.5 dB | 52.8 | 0.0 | 52.8 | 49.5 to 56.1 | 0.0 to 0.1 |
| baseline | 9.5 dB | 0.0 | 0.0 | 0.0 | 0.0 to 0.0 | 0.0 to 0.1 |
| chan_CDLB | 10 dB | 0.0 | 1.6 | 1.6 | 0.0 to 0.0 | 0.8 to 2.1 |
| chan_CDLD | 4.5 dB | 0.0 | 0.0 | 0.0 | 0.0 to 0.0 | 0.0 to 0.1 |
| chan_TDLB | 11 dB | 0.0 | 15.6 | 15.6 | 0.0 to 0.0 | 15.3 to 16.7 |
| chan_TDLC | 11 dB | 0.0 | 24.4 | 24.4 | 0.0 to 0.0 | 22.7 to 26.0 |
| chan_TDLD | 8.5 dB | 0.0 | 0.0 | 0.0 | 0.0 to 0.0 | 0.0 to 0.1 |
| chan_TDLE | 7.5 dB | 0.0 | 0.3 | 0.3 | 0.0 to 0.0 | 0.1 to 0.4 |
| dmrs_0 | 10 dB | 0.0 | 0.1 | 0.1 | 0.0 to 0.0 | 0.0 to 0.1 |
| dmrs_2 | 9.5 dB | 0.0 | 0.0 | 0.0 | 0.0 to 0.0 | 0.0 to 0.1 |
| dop_200 | 9.5 dB | 0.0 | 0.0 | 0.0 | 0.0 to 0.0 | 0.0 to 0.0 |
| dop_50 | 9 dB | 0.0 | 0.0 | 0.0 | 0.0 to 0.0 | 0.0 to 0.1 |
| dop_500 | 12 dB | 30.0 | 0.0 | 30.0 | 27.0 to 36.4 | 0.0 to 0.0 |
| ds_1000ns | 8.5 dB | 0.0 | 65.1 | 65.1 | 0.0 to 0.0 | 59.6 to 67.2 |
| ds_100ns | 10 dB | 0.0 | 0.1 | 0.1 | 0.0 to 0.0 | 0.0 to 0.1 |
| ds_30ns | 10 dB | 0.0 | 0.2 | 0.2 | 0.0 to 0.0 | 0.0 to 0.2 |
| mod_QPSK | 4 dB | 0.0 | 0.9 | 0.9 | 0.0 to 0.0 | 0.2 to 2.7 |

- The estimates lie on a grid, so the tests fire from 550 Hz and from 450 ns.
- **The Doppler test fires when the true Doppler is exactly 500 Hz**, inside the envelope: 30.0% of slots in dop_500 and 52.8% in C6. No scenario has a true Doppler above 500 Hz, so every Doppler trigger here is a false alarm.
- The delay test fires in 65.1% of slots in ds_1000ns and 70.3% in C3, where the true delay spread is outside the envelope. It also fires at 300 ns, inside the envelope, in 24.4% (chan_TDLC) and 15.6% (chan_TDLB).
- R3 still works at 1000 ns in these tests, so falling back there brings no clear gain.
- G2 needs the LMMSE estimation step in every slot, also with LS fallback. That time was not measured.

Rollback against SNR for every rule: `results/lenovo/campaign/summary_rollback.csv`. BLER with Wilson 95% intervals at every point: `summary_points.csv`. Channel-estimate NMSE: `summary_nmse.csv`; R1-LMMSE is better than R1-LS in mean NMSE at all 250 points.

## G. Option B: hidden impairments (scenarios 23 to 30)

Pre-registration, amendments and all times: `reports/preregistration_option_B.md`.

**Data.** 73 SNR points x 10 seeds x 200 slots = 146,000 slots, all with script v4 (`6c721b198a61697acb53e1df833bcd936bca372d290b81bdc9b6d121e2a6f742`). All records passed the check, and a separate Python calculation gives the same BLER, rollback, harmful-rollback, false-trust and G2 values. v4 reproduces v2 in scenarios 1 to 22 and v3 in the five unchanged impaired scenarios bit for bit (seed 1, 200 slots each).

| Scenario | Impairment, not known to any receiver |
|---|---|
| I1a / I1b | Frequency offset 300 / 750 Hz |
| I2a, original pre-registered definition | Early by 0.5 CP, counted from the end of the CP: window at the default position, 18-sample phase ramp left uncorrected |
| I2a (amended by A1) | Window 0.25 CP (9 samples) earlier than the default, 9-sample phase ramp left uncorrected |
| I2b | Window 0.25 CP past the end of the CP, that is 0.75 CP later than the default |
| I3a / I3b | Wiener phase noise, 3 dB linewidth 200 Hz / 1 kHz |
| I4a / I4b | Gaussian interference on 6 random contiguous PRBs, SIR 10 / 0 dB |

**"I2a, original pre-registered definition"** ran with script v3 unchanged (`06e05061be39471f88541d35eeb9ba2324a3bb844b931d505a6e29a82386a429`): 19 SNR points, 38,000 further slots, all passing the same checks. Its scenario index and seeds are those of I2a. At the 9 common SNR points (7 to 11 dB, 18,000 slots) seeds, channel reference, noise variance and block size are identical in both versions. Its coarse scan was repeated and equals the first v3 scan in every slot.

**R0 is not an upper bound here.** It keeps the perfect channel of the unimpaired link and receives the impaired signal, so it does not follow phase or timing errors.

### G1. Amendments and added points

- **Amendments A1 (I2a), A2 (I4 noise estimate) and A4 (no crossing for G1) were made after the v3 coarse scan had been opened and reported, and before any full-campaign result was analysed.** They are not pre-result amendments.
- **A1 rested on an incorrect reading of the v3 implementation.** A1 said that I2a equals the default window and is not an impairment. Only the window position is the same; v3 left its 18-sample phase ramp uncorrected. Both versions are reported.
- **The amendment changed the outcome of I2a.** R3 fails with the original definition and works with the amended one.
- The full campaign of the original definition was decided after its coarse scan and the v4 results had been seen. Added points: 30 dB, because R3 has no crossing (A4); then 11 and 18.5 dB, to complete the +/-2 dB windows. The last two changed no crossing.
- Under the original rule, I2b would have been reported separately as "G1 fails, rule reaches 10%". Under A4 it counts as "yes".
- Four points (8,000 slots) were added after the planned campaign to complete the +/-2 dB windows: I1a 7.5 dB; I2b 19, 19.5 and 20 dB. They moved one crossing: CRC (LS) in I2b, from 20.10 to 19.94 dB.

### G2. Pre-registered question

Does an output-based rule reach 10% BLER at a lower SNR than G1? Entries are the gain over G1 in dB with the paired 95% bootstrap interval. H5 and H5c equal R5 and R5c, because G1 never triggers. The CRC columns are the upper bound.

| Scenario | R5 = H5 (LS) | R5c = H5c (LS) | R5 = H5 (LMMSE) | R5c = H5c (LMMSE) | CRC (LS) | CRC (LMMSE) |
|---|---|---|---|---|---|---|
| I1a | no 0.01 [0.00, 0.02] | no -0.02 [-0.05, 0.00] | no 0.01 [0.00, 0.03] | **YES** 0.08 [0.03, 0.17] | 0.10 [0.05, 0.22] | 0.54 [0.28, 0.94] |
| I1b | no (neither reaches 10%) | no (neither reaches 10%) | no (neither reaches 10%) | no (neither reaches 10%) | none | none |
| I2a, original pre-registered definition | **YES** (A4: G1 fails) | **YES** (A4: G1 fails) | **YES** (A4: G1 fails) | **YES** (A4: G1 fails) | reaches 10% at 20.33 | reaches 10% at 9.03 |
| I2a | no -0.01 [-0.03, 0.00] | no, worse -0.10 [-0.22, -0.05] | **YES** 0.10 [0.06, 0.16] | **YES** 0.24 [0.17, 0.38] | 0.04 [0.02, 0.08] | 0.80 [0.33, 1.05] |
| I2b | **YES** (A4: G1 fails) | no (neither reaches 10%) | **YES** (A4: G1 fails) | **YES** (A4: G1 fails) | reaches 10% at 19.94 | reaches 10% at 14.82 |
| I3a | no (neither reaches 10%) | no (neither reaches 10%) | no (neither reaches 10%) | no (neither reaches 10%) | none | none |
| I3b | no (neither reaches 10%) | no (neither reaches 10%) | no (neither reaches 10%) | no (neither reaches 10%) | none | none |
| I4a | no -0.02 [-0.08, 0.00] | no -0.01 [-0.04, 0.00] | no 0.00 [0.00, 0.00] | no 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] | 0.09 [0.02, 0.27] |
| I4b | no (neither reaches 10%) | no (neither reaches 10%) | no (neither reaches 10%) | no (neither reaches 10%) | none | none |

**Answer with the amended I2a (script v4): yes in 6 of 32 combinations of scenario and rule, in I1a, I2a and I2b.** Three have an interval above zero (0.08 to 0.24 dB), and three count under A4 (I2b). Five of the six use LMMSE fallback.

**Answer with the original I2a instead: yes in 8 of 32.** All four rules reach 10% BLER there and G1 does not. These four count only under A4; no interval can be computed, and under the rule written before the runs (Part 2, item 9) they are "G1 fails, rule reaches 10%", reported separately.

The intervals are not corrected for the number of comparisons.

**In the original I2a, the rules follow R1 and add little or nothing to it.** R5 has the same crossing as its own R1. R5c gains 0.02 dB over R1-LS (interval 0.00 to 0.07, lower end just above zero) and has no significant difference to R1-LMMSE. The benefit is protection from a failing R3.

**In the five LMMSE cases of I1a, the amended I2a and I2b, R1-LMMSE alone is better than the rule**, with an interval that excludes zero. Gain of the rule over its own R1, in dB:

| Scenario | R1-LMMSE minus R5 (LMMSE) | R1-LMMSE minus R5c (LMMSE) | R1-LS minus R5 (LS) | R1-LS minus R5c (LS) |
|---|---|---|---|---|
| I1a | -0.53 [-0.92, -0.28] | -0.46 [-0.83, -0.23] | 0.02 [-0.04, 0.09] | -0.01 [-0.07, 0.06] |
| I1b | n/a | n/a | n/a | n/a |
| I2a, original pre-registered definition | 0.00 [0.00, 0.00] | -0.03 [-0.06, 0.00] | 0.00 [0.00, 0.00] | 0.02 [0.00, 0.07] |
| I2a | -0.70 [-0.96, -0.26] | -0.56 [-0.79, -0.13] | 1.54 [1.00, 1.86] | 1.45 [0.85, 1.78] |
| I2b | -2.01 [-2.39, -1.77] | -0.39 [-0.78, -0.14] | n/a | n/a |
| I3a | n/a | n/a | n/a | n/a |
| I3b | n/a | n/a | n/a | n/a |
| I4a | 0.12 [-0.01, 0.43] | 0.12 [-0.01, 0.43] | 0.57 [0.27, 0.94] | 0.58 [0.27, 0.96] |
| I4b | n/a | n/a | n/a | n/a |

R5 (LS) in I2b beats both of its parts: neither R3 nor R1-LS reaches 10%, and R5 (LS) does at 23.06 dB. R1-LMMSE alone needs 14.85 dB there.

The rules also do harm. R5c (LS) is worse than G1 in the amended I2a. In I3a and I4b, where nothing reaches 10%, both rules have a clearly higher BLER than R3 (section G4).

### G3. SNR at 10% BLER (dB)

| Scenario | R0 | R1-LS | R1-LMMSE | R3 = G1 | R3 gain over R1-LS | R3 gain over R1-LMMSE |
|---|---|---|---|---|---|---|
| I1a | none | 9.87 [9.73, 10.07] | 9.32 [8.97, 9.57] | 9.86 [9.71, 10.06] | 0.01 [-0.05, 0.09] | -0.54 [-0.94, -0.28] |
| I1b | none | none | none | none | n/a | n/a |
| I2a, original pre-registered definition | none | 20.35 [20.20, 20.56] | 9.03 [8.84, 9.52] | none | n/a | n/a |
| I2a | none | 11.40 [10.89, 11.70] | 9.06 [8.85, 9.54] | 9.85 [9.76, 9.99] | 1.54 [1.01, 1.87] | -0.80 [-1.05, -0.33] |
| I2b | none | none | 14.85 [14.73, 15.04] | none | n/a | n/a |
| I3a | none | none | none | none | n/a | n/a |
| I3b | none | none | none | none | n/a | n/a |
| I4a | 9.58 [9.38, 9.83] | 10.30 [10.09, 10.53] | 9.83 [9.45, 10.11] | 9.71 [9.44, 10.04] | 0.59 [0.27, 0.97] | 0.12 [-0.01, 0.43] |
| I4b | none | none | none | none | n/a | n/a |

**Where R3 fails or loses:**

- No 10% crossing up to 30 dB: the original I2a, I1b, I2b, I3a, I3b and I4b.
- Original I2a: R3 has a BLER of at least 0.979 at every SNR, while R1-LMMSE reaches 10% at 9.03 dB and R1-LS at 20.35 dB.
- I2b: R3 fails and R1-LMMSE works.
- I1a and the amended I2a: R3 works but needs 0.54 and 0.80 dB more than R1-LMMSE.
- I4a: no significant difference to R1-LMMSE.
- I3a and I4b: nobody reaches 10%, but R3 has by far the lowest BLER of the single receivers.
- I1b and I3b: every receiver and rule fails (BLER 0.998 or more at 30 dB).

Selection rules:

| Scenario | R5 = H5 (LS) | R5c = H5c (LS) | R5 = H5 (LMMSE) | R5c = H5c (LMMSE) | CRC (LS) | CRC (LMMSE) | G2 (LS) | G2 (LMMSE) |
|---|---|---|---|---|---|---|---|---|
| I1a | 9.85 [9.70, 10.05] | 9.88 [9.72, 10.07] | 9.85 [9.71, 10.04] | 9.78 [9.65, 9.95] | 9.76 [9.59, 9.96] | 9.32 [8.97, 9.57] | 9.86 [9.71, 10.06] | 9.86 [9.71, 10.06] |
| I1b | none | none | none | none | none | none | none | none |
| I2a, original pre-registered definition | 20.35 [20.20, 20.56] | 20.33 [20.16, 20.55] | 9.03 [8.84, 9.52] | 9.06 [8.85, 9.53] | 20.33 [20.16, 20.55] | 9.03 [8.84, 9.52] | none | none |
| I2a | 9.86 [9.76, 10.01] | 9.95 [9.83, 10.17] | 9.76 [9.66, 9.87] | 9.61 [9.52, 9.69] | 9.81 [9.72, 9.93] | 9.06 [8.85, 9.54] | 9.85 [9.76, 9.99] | 9.85 [9.76, 9.99] |
| I2b | 23.06 [20.77, 23.28] | none | 16.86 [16.71, 17.22] | 15.24 [14.92, 15.63] | 19.94 [18.89, 20.62] | 14.82 [14.71, 14.97] | none | none |
| I3a | none | none | none | none | none | none | none | none |
| I3b | none | none | none | none | none | none | none | none |
| I4a | 9.73 [9.45, 10.05] | 9.72 [9.44, 10.04] | 9.71 [9.44, 10.04] | 9.71 [9.44, 10.04] | 9.71 [9.44, 10.04] | 9.61 [9.40, 10.00] | 9.71 [9.44, 10.04] | 9.71 [9.44, 10.04] |
| I4b | none | none | none | none | none | none | none | none |

### G4. BLER at 30 dB where G1 has no crossing

| Scenario | Rule | BLER at 30 dB [Wilson 95%] |
|---|---|---|
| I1b | R1-LS | 1.000 [0.998, 1.000] |
| I1b | R1-LMMSE | 1.000 [0.998, 1.000] |
| I1b | R3 = G1 | 1.000 [0.998, 1.000] |
| I1b | R5 (LS) | 1.000 [0.998, 1.000] |
| I1b | R5c (LS) | 1.000 [0.998, 1.000] |
| I1b | R5 (LMMSE) | 1.000 [0.998, 1.000] |
| I1b | R5c (LMMSE) | 1.000 [0.998, 1.000] |
| I1b | CRC (LS) | 1.000 [0.998, 1.000] |
| I1b | CRC (LMMSE) | 1.000 [0.998, 1.000] |
| I2a, original pre-registered definition | R1-LS | 0.000 [0.000, 0.002] |
| I2a, original pre-registered definition | R1-LMMSE | 0.000 [0.000, 0.002] |
| I2a, original pre-registered definition | R3 = G1 | 0.984 [0.977, 0.988] |
| I2a, original pre-registered definition | R5 (LS) | 0.002 [0.001, 0.005] |
| I2a, original pre-registered definition | R5c (LS) | 0.000 [0.000, 0.002] |
| I2a, original pre-registered definition | R5 (LMMSE) | 0.002 [0.001, 0.005] |
| I2a, original pre-registered definition | R5c (LMMSE) | 0.000 [0.000, 0.002] |
| I2a, original pre-registered definition | CRC (LS) | 0.000 [0.000, 0.002] |
| I2a, original pre-registered definition | CRC (LMMSE) | 0.000 [0.000, 0.002] |
| I2b | R1-LS | 0.168 [0.152, 0.185] |
| I2b | R1-LMMSE | 0.017 [0.012, 0.024] |
| I2b | R3 = G1 | 0.192 [0.175, 0.209] |
| I2b | R5 (LS) | 0.096 [0.084, 0.110] |
| I2b | R5c (LS) | 0.142 [0.127, 0.158] |
| I2b | R5 (LMMSE) | 0.043 [0.035, 0.053] |
| I2b | R5c (LMMSE) | 0.019 [0.014, 0.026] |
| I2b | CRC (LS) | 0.070 [0.059, 0.081] |
| I2b | CRC (LMMSE) | 0.013 [0.008, 0.018] |
| I3a | R1-LS | 0.783 [0.764, 0.801] |
| I3a | R1-LMMSE | 0.767 [0.748, 0.785] |
| I3a | R3 = G1 | 0.390 [0.369, 0.412] |
| I3a | R5 (LS) | 0.591 [0.569, 0.612] |
| I3a | R5c (LS) | 0.469 [0.447, 0.491] |
| I3a | R5 (LMMSE) | 0.576 [0.554, 0.597] |
| I3a | R5c (LMMSE) | 0.485 [0.464, 0.507] |
| I3a | CRC (LS) | 0.389 [0.367, 0.410] |
| I3a | CRC (LMMSE) | 0.387 [0.366, 0.409] |
| I3b | R1-LS | 1.000 [0.998, 1.000] |
| I3b | R1-LMMSE | 1.000 [0.998, 1.000] |
| I3b | R3 = G1 | 0.998 [0.994, 0.999] |
| I3b | R5 (LS) | 0.999 [0.996, 1.000] |
| I3b | R5c (LS) | 0.998 [0.994, 0.999] |
| I3b | R5 (LMMSE) | 0.999 [0.996, 1.000] |
| I3b | R5c (LMMSE) | 0.998 [0.994, 0.999] |
| I3b | CRC (LS) | 0.998 [0.994, 0.999] |
| I3b | CRC (LMMSE) | 0.998 [0.994, 0.999] |
| I4b | R1-LS | 0.801 [0.783, 0.818] |
| I4b | R1-LMMSE | 0.745 [0.725, 0.764] |
| I4b | R3 = G1 | 0.184 [0.168, 0.202] |
| I4b | R5 (LS) | 0.233 [0.215, 0.252] |
| I4b | R5c (LS) | 0.651 [0.630, 0.672] |
| I4b | R5 (LMMSE) | 0.233 [0.215, 0.252] |
| I4b | R5c (LMMSE) | 0.606 [0.584, 0.627] |
| I4b | CRC (LS) | 0.184 [0.168, 0.202] |
| I4b | CRC (LMMSE) | 0.182 [0.166, 0.200] |

### G5. Rollback / harmful rollback / false trust (% of slots)

At the operating point of each rule. An asterisk means the rule has no crossing; the value is then at 30 dB.

| Scenario | R5 = H5 (LS) | R5c = H5c (LS) | R5 = H5 (LMMSE) | R5c = H5c (LMMSE) | G2 (LS) | G2 (LMMSE) |
|---|---|---|---|---|---|---|
| I1a | 10 dB: 4.9 / 0.0 / 0.5 | 10 dB: 38.5 / 0.1 / 0.6 | 10 dB: 2.9 / 0.0 / 2.5 | 10 dB: 62.6 / 0.0 / 1.9 | 10 dB: 0.1 / 0.0 / 0.6 | 10 dB: 0.1 / 0.0 / 2.6 |
| I1b | 30 dB*: 100.0 / 0.0 / 0.0 | 30 dB*: 10.3 / 0.0 / 0.0 | 30 dB*: 100.0 / 0.0 / 0.0 | 30 dB*: 82.2 / 0.0 / 0.0 | 30 dB*: 100.0 / 0.0 / 0.0 | 30 dB*: 100.0 / 0.0 / 0.0 |
| I2a, original pre-registered definition | 20.5 dB: 99.1 / 0.1 / 0.0 | 20.5 dB: 96.4 / 0.0 / 0.0 | 9 dB: 100.0 / 0.0 / 0.0 | 9 dB: 100.0 / 0.0 / 0.1 | 30 dB*: 0.0 / 0.0 / 98.4 | 30 dB*: 0.0 / 0.0 / 98.4 |
| I2a | 10 dB: 4.5 / 0.1 / 0.4 | 10 dB: 38.4 / 1.1 / 0.2 | 10 dB: 4.6 / 0.0 / 2.9 | 9.5 dB: 76.2 / 0.0 / 2.2 | 10 dB: 0.0 / 0.0 / 0.4 | 10 dB: 0.0 / 0.0 / 3.6 |
| I2b | 23 dB: 32.2 / 1.5 / 0.1 | 30 dB*: 73.2 / 7.2 / 0.1 | 17 dB: 34.8 / 0.1 / 4.6 | 15 dB: 91.8 / 0.1 / 1.8 | 30 dB*: 0.0 / 0.0 / 12.2 | 30 dB*: 0.0 / 0.0 / 17.9 |
| I3a | 30 dB*: 44.5 / 20.1 / 0.1 | 30 dB*: 26.2 / 8.0 / 0.1 | 30 dB*: 42.1 / 18.6 / 0.2 | 30 dB*: 30.4 / 9.7 / 0.1 | 30 dB*: 10.4 / 4.3 / 0.1 | 30 dB*: 10.4 / 3.6 / 0.1 |
| I3b | 30 dB*: 87.2 / 0.1 / 0.0 | 30 dB*: 36.4 / 0.0 / 0.0 | 30 dB*: 83.8 / 0.1 / 0.0 | 30 dB*: 57.0 / 0.0 / 0.0 | 30 dB*: 47.5 / 0.1 / 0.0 | 30 dB*: 47.5 / 0.1 / 0.0 |
| I4a | 9.5 dB: 4.8 / 0.1 / 0.0 | 9.5 dB: 6.5 / 0.1 / 0.0 | 9.5 dB: 2.8 / 0.0 / 0.4 | 9.5 dB: 10.6 / 0.0 / 0.4 | 9.5 dB: 0.0 / 0.0 / 0.0 | 9.5 dB: 0.0 / 0.0 / 0.4 |
| I4b | 30 dB*: 13.7 / 4.9 / 0.1 | 30 dB*: 56.6 / 46.7 / 0.1 | 30 dB*: 13.2 / 4.8 / 0.2 | 30 dB*: 55.0 / 42.1 / 0.2 | 30 dB*: 0.4 / 0.2 / 0.1 | 30 dB*: 0.4 / 0.2 / 0.2 |

G2 equals G1 in I1a, both versions of I2a, I2b and I4a to 0.01 dB or at 30 dB: the Doppler and delay tests do not detect these errors.

Files in `results/lenovo/drift/campaign/`, and in `results/lenovo/I2a_original/campaign/` for the original I2a: `summary_points.csv`, `summary_operating.csv`, `summary_rollback.csv`, `summary_g2_tests.csv`, `crossings_bootstrap.csv`.

## H. Confidently wrong bits, p_cw

Specification, fixed before the run: `reports/prespecification_pcw_tau.md`. p_cw is the share of all coded bits with |LLR| > ln 4 and the wrong sign.

**Data.** Script v5 (`9e3a2f737023673bac6d829be8d1f038524854e7dc9b1d107ae917eec106cbac`), baseline and dmrs_2, 44,000 slots in 0.18 h. v5 equals v4 in all 35 columns at baseline 10 dB, seed 1. All records passed the check, and the 10,000 slots that also exist in the v2 campaign are identical in every old column. A separate Python calculation gives the same means; with other random draws, no interval limit moves by more than 8% of the interval width.

Values in %, with the 95% bootstrap interval over slots.

### H1. baseline

| SNR (dB) | p_cw R1-LS (%) | p_cw R1-LMMSE (%) | p_cw R3 (%) | Raw BER R3 (%) | BLER R3 |
|---|---|---|---|---|---|
| -2 | 3.642 [3.594, 3.689] | 3.417 [3.367, 3.463] | 19.114 [18.880, 19.327] | 23.69 | 0.9965 |
| 0 | 3.889 [3.847, 3.932] | 3.640 [3.600, 3.682] | 14.872 [14.647, 15.102] | 18.43 | 0.9755 |
| 2 | 3.661 [3.616, 3.703] | 3.378 [3.335, 3.420] | 11.408 [11.202, 11.615] | 14.42 | 0.8875 |
| 4 | 3.162 [3.114, 3.213] | 2.846 [2.801, 2.896] | 7.947 [7.766, 8.145] | 10.41 | 0.6995 |
| 6 | 2.337 [2.283, 2.390] | 2.067 [2.018, 2.115] | 4.887 [4.735, 5.039] | 6.84 | 0.4115 |
| 8 | 1.647 [1.595, 1.695] | 1.430 [1.385, 1.475] | 2.813 [2.708, 2.915] | 4.39 | 0.2030 |
| 10 | 1.028 [0.989, 1.074] | 0.889 [0.853, 0.928] | 1.367 [1.307, 1.434] | 2.58 | 0.0760 |
| 12 | 0.563 [0.533, 0.597] | 0.483 [0.456, 0.512] | 0.516 [0.488, 0.547] | 1.34 | 0.0205 |
| 14 | 0.288 [0.267, 0.310] | 0.245 [0.228, 0.264] | 0.152 [0.142, 0.163] | 0.66 | 0.0045 |
| 16 | 0.131 [0.119, 0.144] | 0.112 [0.102, 0.123] | 0.032 [0.029, 0.034] | 0.30 | 0.0015 |
| 18 | 0.065 [0.057, 0.073] | 0.055 [0.048, 0.063] | 0.004 [0.004, 0.005] | 0.15 | 0.0005 |
| **mean 12 to 18** | 0.262 [0.252, 0.272] | 0.224 [0.215, 0.233] | 0.176 [0.168, 0.184] |  |  |

### H2. dmrs_2

| SNR (dB) | p_cw R1-LS (%) | p_cw R1-LMMSE (%) | p_cw R3 (%) | Raw BER R3 (%) | BLER R3 |
|---|---|---|---|---|---|
| -2 | 3.640 [3.590, 3.691] | 3.403 [3.354, 3.451] | 22.022 [21.846, 22.199] | 27.99 | 1.0000 |
| 0 | 3.905 [3.863, 3.941] | 3.621 [3.581, 3.657] | 19.449 [19.250, 19.649] | 24.40 | 1.0000 |
| 2 | 3.692 [3.652, 3.734] | 3.334 [3.294, 3.376] | 16.851 [16.638, 17.067] | 21.26 | 0.9980 |
| 4 | 3.178 [3.129, 3.226] | 2.769 [2.720, 2.817] | 14.354 [14.169, 14.545] | 18.45 | 0.9855 |
| 6 | 2.389 [2.335, 2.442] | 2.026 [1.976, 2.075] | 12.131 [11.956, 12.286] | 15.97 | 0.9635 |
| 8 | 1.667 [1.616, 1.721] | 1.383 [1.339, 1.431] | 10.058 [9.887, 10.214] | 13.70 | 0.9315 |
| 10 | 0.995 [0.958, 1.040] | 0.807 [0.776, 0.845] | 8.672 [8.534, 8.815] | 12.05 | 0.9075 |
| 12 | 0.555 [0.527, 0.588] | 0.446 [0.422, 0.472] | 7.768 [7.639, 7.898] | 10.90 | 0.8765 |
| 14 | 0.316 [0.293, 0.339] | 0.253 [0.234, 0.272] | 7.312 [7.181, 7.441] | 10.27 | 0.8725 |
| 16 | 0.143 [0.129, 0.157] | 0.112 [0.100, 0.124] | 6.990 [6.869, 7.125] | 9.59 | 0.8460 |
| 18 | 0.064 [0.055, 0.073] | 0.049 [0.042, 0.057] | 6.867 [6.737, 6.995] | 9.22 | 0.8390 |
| **mean 12 to 18** | 0.270 [0.259, 0.280] | 0.215 [0.207, 0.224] | 7.234 [7.170, 7.300] |  |  |

**Findings**

- **dmrs_2: R3 stays confidently wrong at high SNR.** Its mean over 12 to 18 dB is 7.23%, against 0.27% for R1-LS and 0.21% for R1-LMMSE. It still falls slowly, from 7.77% at 12 dB to 6.87% at 18 dB, so "plateau" describes a slow decline, not a constant.
- **baseline: there is no plateau.** p_cw of R3 falls from 0.516% at 12 dB to 0.0043% at 18 dB. The mean over 12 to 18 dB (0.176%) is dominated by the 12 dB point and should not be called a floor.
- **baseline: R3 is more often confidently wrong than both R1 receivers up to 10 dB, and less often from 14 dB.** The raw bit error rates are nearly the same, so at low SNR more of the wrong bits of R3 have large LLRs.
- The run covers two scenarios only. It says nothing about p_cw in the others.

## I. Sensitivity of R5 to tau, and two ensembles

Offline, from the saved records of all 31 scenarios; no new simulation. Specification: `reports/prespecification_pcw_tau.md`. R5 uses R1 if the disagreement d is above tau. OR trusts R3 if R5 or R5c trusts it; AND only if both do (tau = 0.05). Files: `results/lenovo/tau_ensemble/summary_tau.csv` and `summary_ensemble.csv`, which also hold the paired gains over R3, G1, the own R1, R5 and R5c.

**Checks.** The calculation reproduces every published crossing and interval exactly. A separate MATLAB calculation gives the same crossings, gains, BLER, rollback, harmful rollback and false trust in all 496 rows (largest difference 4e-15). With other random draws, 8 of 1,152 intervals move by more than 0.1 dB, the largest by 0.22 dB (C6, LMMSE, tau 0.01).

**Rounding in two published limits.** In the bootstrap of the configuration-aware rules, a resampled BLER of exactly 10% could count as just above 10%. This moves 2 of 620 published limits, by at most 0.004 dB. One changes at two decimals: the lower limit of G2 (LS) in C6 is 15.22, not 15.23 dB. The published files are unchanged; the new files do not have this effect.

### I1. Findings

- **No single tau works in all scenarios.** At tau 0.10 and above, R5 never reaches 10% BLER with 2 additional DMRS (C1, C2, dmrs_2), because it keeps the failing R3. At tau 0.05 and below, it reaches 10% wherever R1 or R3 does, but gives up most of the gain of R3 at 500 Hz with 16-QAM (dop_500, C3, C6), and with LS fallback also with QPSK (C4).
- **tau 0.01 and 0.02 almost reduce R5 to R1.**
- **OR keeps both properties.** It reaches 10% wherever R1 or R3 does and stays close to R3 at 500 Hz. It is not better than R5c overall: against R5c it is significantly better in 5 and worse in 8 of the scenario and fallback pairs. Better: C6 (LS) 0.06, chan_TDLB (LS) 0.04, chan_TDLC (LS) 0.03, ds_100ns (LS) 0.01, I2a (LS) 0.10. Worse: C1 (LMMSE) -0.03, C4 (LMMSE) -0.02, dmrs_2 (LS) -0.03, dmrs_2 (LMMSE) -0.02, mod_QPSK (LMMSE) -0.05, I1a (LMMSE) -0.08, I2a (LMMSE) -0.20, I2b (LMMSE) -1.72 (dB).
- **AND behaves like R5** at 500 Hz and has the same large losses.
- **None of these rules is better than R1-LMMSE alone in I1a, I2a and I2b.** With LMMSE fallback, OR loses 2.11 dB to it in I2b.
- tau = 0.05 remains the rule of the paper. The sweep was not used to choose another value. Intervals are not corrected for multiple comparisons.

| Rule (LS fallback) | No 10% BLER although R1 or R3 reaches it | Largest loss to the better of R1 and R3 |
|---|---|---|
| R5, tau 0.01 | - | 6.83 dB (C6) |
| R5, tau 0.02 | - | 6.83 dB (C6) |
| R5, tau 0.05 | - | 6.27 dB (C6) |
| R5, tau 0.1 | C1, C2, dmrs_2 | 2.42 dB (C4) |
| R5, tau 0.2 | C1, C2, dmrs_2, I2a (original) | 0.51 dB (mod_QPSK) |
| R5, tau 0.5 | C1, C2, dmrs_2, I2a (original) | 0.51 dB (mod_QPSK) |
| R5c | - | 0.65 dB (C2) |
| OR | - | 0.65 dB (C2) |
| AND | - | 6.27 dB (C6) |
| G1 | I2a (original) | 0.51 dB (mod_QPSK) |

| Rule (LMMSE fallback) | No 10% BLER although R1 or R3 reaches it | Largest loss to the better of R1 and R3 |
|---|---|---|
| R5, tau 0.01 | - | 4.90 dB (C6) |
| R5, tau 0.02 | - | 4.90 dB (C6) |
| R5, tau 0.05 | - | 3.95 dB (C6) |
| R5, tau 0.1 | C1, C2, dmrs_2, I2b | 0.80 dB (I2a) |
| R5, tau 0.2 | C1, C2, dmrs_2, I2b, I2a (original) | 0.80 dB (I2a) |
| R5, tau 0.5 | C1, C2, dmrs_2, I2b, I2a (original) | 0.80 dB (I2a) |
| R5c | - | 0.64 dB (mod_QPSK) |
| OR | - | 2.11 dB (I2b) |
| AND | - | 3.95 dB (C6) |
| G1 | I2b, I2a (original) | 0.80 dB (I2a) |

### I2. SNR at 10% BLER (dB), R5 with LS fallback

| Scenario | tau 0.01 | tau 0.02 | tau 0.05 | tau 0.10 | tau 0.20 | tau 0.50 | R1-LS | R3 |
|---|---|---|---|---|---|---|---|---|
| C1 | 10.83 [10.66, 11.05] | 10.83 [10.66, 11.05] | 10.85 [10.68, 11.06] | none | none | none | 10.83 | none |
| C2 | 9.90 [9.77, 10.15] | 9.90 [9.77, 10.15] | 9.90 [9.77, 10.15] | none | none | none | 9.90 | none |
| C3 | 11.83 [11.66, 12.04] | 11.83 [11.66, 12.04] | 11.61 [11.40, 11.77] | 9.56 [9.33, 9.67] | 9.56 [9.33, 9.67] | 9.56 [9.33, 9.67] | 11.83 | 9.56 |
| C4 | 6.66 [6.49, 6.79] | 6.66 [6.49, 6.79] | 6.65 [6.48, 6.78] | 6.23 [6.03, 6.40] | 4.01 [3.85, 4.15] | 3.81 [3.68, 3.96] | 6.66 | 3.81 |
| C5 | 7.96 [7.92, 8.01] | 7.96 [7.92, 8.01] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.96 | 7.77 |
| C6 | 18.67 [17.85, 20.61] | 18.67 [17.85, 20.61] | 18.11 [17.00, 18.66] | 12.51 [11.82, 12.68] | 11.84 [11.43, 12.27] | 11.83 [11.42, 12.26] | 18.67 | 11.83 |
| baseline | 9.81 [9.43, 10.07] | 9.81 [9.43, 10.07] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.81 | 9.25 |
| chan_CDLB | 10.27 [10.14, 10.41] | 10.27 [10.14, 10.41] | 9.91 [9.74, 10.10] | 9.91 [9.74, 10.10] | 9.91 [9.74, 10.10] | 9.91 [9.74, 10.10] | 10.27 | 9.91 |
| chan_CDLD | 4.45 [4.35, 4.56] | 4.45 [4.35, 4.56] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.45 | 4.33 |
| chan_TDLB | 11.15 [10.97, 11.30] | 11.15 [10.97, 11.30] | 10.84 [10.74, 10.98] | 10.84 [10.74, 10.98] | 10.84 [10.74, 10.98] | 10.84 [10.74, 10.98] | 11.15 | 10.84 |
| chan_TDLC | 11.43 [11.24, 11.60] | 11.43 [11.24, 11.60] | 11.05 [10.88, 11.23] | 11.05 [10.88, 11.23] | 11.05 [10.88, 11.23] | 11.05 [10.88, 11.23] | 11.43 | 11.05 |
| chan_TDLD | 8.65 [8.56, 8.72] | 8.65 [8.56, 8.72] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.65 | 8.28 |
| chan_TDLE | 7.88 [7.83, 7.92] | 7.88 [7.83, 7.92] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.88 | 7.61 |
| dmrs_0 | 9.89 [9.75, 10.05] | 9.89 [9.75, 10.05] | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.89 | 9.79 |
| dmrs_2 | 9.67 [9.48, 9.81] | 9.67 [9.48, 9.81] | 9.70 [9.50, 9.84] | none | none | none | 9.67 | none |
| dop_200 | 9.74 [9.65, 9.84] | 9.74 [9.65, 9.84] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.74 | 9.60 |
| dop_50 | 9.42 [9.28, 9.65] | 9.42 [9.28, 9.65] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.42 | 9.24 |
| dop_500 | 14.78 [13.82, 15.04] | 14.78 [13.82, 15.04] | 13.81 [13.39, 14.68] | 10.14 [9.94, 10.32] | 10.12 [9.93, 10.29] | 10.12 [9.93, 10.29] | 14.78 | 10.12 |
| ds_1000ns | 8.82 [8.67, 9.03] | 8.82 [8.67, 9.03] | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] | 8.82 | 8.65 |
| ds_100ns | 10.29 [10.14, 10.51] | 10.29 [10.14, 10.51] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.29 | 10.15 |
| ds_30ns | 10.38 [10.12, 10.65] | 10.38 [10.12, 10.65] | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.38 | 10.11 |
| mod_QPSK | 3.42 [3.15, 3.72] | 3.43 [3.16, 3.75] | 3.93 [3.47, 4.11] | 3.93 [3.47, 4.11] | 3.93 [3.47, 4.11] | 3.93 [3.47, 4.11] | 3.42 | 3.93 |
| I1a | 9.87 [9.73, 10.07] | 9.87 [9.73, 10.07] | 9.85 [9.70, 10.05] | 9.86 [9.71, 10.06] | 9.86 [9.71, 10.06] | 9.86 [9.71, 10.06] | 9.87 | 9.86 |
| I1b | none | none | none | none | none | none | none | none |
| I2a | 11.40 [10.89, 11.70] | 11.24 [10.87, 11.62] | 9.86 [9.76, 10.01] | 9.85 [9.76, 9.99] | 9.85 [9.76, 9.99] | 9.85 [9.76, 9.99] | 11.40 | 9.85 |
| I2b | none | none | 23.06 [20.77, 23.28] | none | none | none | none | none |
| I3a | none | none | none | none | none | none | none | none |
| I3b | none | none | none | none | none | none | none | none |
| I4a | 10.30 [10.09, 10.53] | 10.30 [10.09, 10.53] | 9.73 [9.45, 10.05] | 9.71 [9.44, 10.04] | 9.71 [9.44, 10.04] | 9.71 [9.44, 10.04] | 10.30 | 9.71 |
| I4b | none | none | none | none | none | none | none | none |
| I2a, original pre-registered definition | 20.35 [20.20, 20.56] | 20.35 [20.20, 20.56] | 20.35 [20.20, 20.56] | 21.35+ [21.09, 21.78] | none | none | 20.35 | none |

### I3. SNR at 10% BLER (dB), R5 with LMMSE fallback

| Scenario | tau 0.01 | tau 0.02 | tau 0.05 | tau 0.10 | tau 0.20 | tau 0.50 | R1-LMMSE | R3 |
|---|---|---|---|---|---|---|---|---|
| C1 | 10.05 [9.86, 10.21] | 10.05 [9.86, 10.21] | 10.08 [9.89, 10.24] | none | none | none | 10.05 | none |
| C2 | 9.61 [9.43, 9.74] | 9.61 [9.43, 9.74] | 9.62 [9.45, 9.75] | none | none | none | 9.61 | none |
| C3 | 10.53 [10.37, 10.67] | 10.53 [10.37, 10.67] | 10.13 [9.94, 10.31] | 9.56 [9.33, 9.67] | 9.56 [9.33, 9.67] | 9.56 [9.33, 9.67] | 10.53 | 9.56 |
| C4 | 3.71 [3.50, 3.89] | 3.71 [3.50, 3.89] | 3.82 [3.69, 4.00] | 3.81 [3.68, 3.96] | 3.81 [3.68, 3.96] | 3.81 [3.68, 3.96] | 3.71 | 3.81 |
| C5 | 7.84 [7.80, 7.89] | 7.84 [7.80, 7.89] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.84 | 7.77 |
| C6 | 16.73 [15.72, 17.07] | 16.73 [15.72, 17.07] | 15.78 [14.96, 16.76] | 12.52 [11.98, 12.74] | 11.84 [11.43, 12.26] | 11.83 [11.42, 12.26] | 16.73 | 11.83 |
| baseline | 9.24 [8.97, 9.53] | 9.24 [8.97, 9.53] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.24 | 9.25 |
| chan_CDLB | 10.03 [9.81, 10.16] | 10.03 [9.81, 10.16] | 9.91 [9.74, 10.10] | 9.91 [9.74, 10.10] | 9.91 [9.74, 10.10] | 9.91 [9.74, 10.10] | 10.03 | 9.91 |
| chan_CDLD | 4.28 [4.20, 4.37] | 4.28 [4.20, 4.37] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.28 | 4.33 |
| chan_TDLB | 10.87 [10.76, 11.02] | 10.87 [10.76, 11.02] | 10.84 [10.74, 10.98] | 10.84 [10.74, 10.98] | 10.84 [10.74, 10.98] | 10.84 [10.74, 10.98] | 10.87 | 10.84 |
| chan_TDLC | 11.06 [10.89, 11.21] | 11.06 [10.89, 11.21] | 11.05 [10.88, 11.23] | 11.05 [10.88, 11.23] | 11.05 [10.88, 11.23] | 11.05 [10.88, 11.23] | 11.06 | 11.05 |
| chan_TDLD | 8.47 [8.40, 8.57] | 8.47 [8.40, 8.57] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.47 | 8.28 |
| chan_TDLE | 7.75 [7.71, 7.79] | 7.75 [7.71, 7.79] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.75 | 7.61 |
| dmrs_0 | 9.70 [9.48, 9.89] | 9.70 [9.48, 9.89] | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.79 [9.66, 9.98] | 9.70 | 9.79 |
| dmrs_2 | 9.25 [8.97, 9.53] | 9.25 [8.97, 9.53] | 9.28 [8.98, 9.54] | none | none | none | 9.25 | none |
| dop_200 | 9.61 [9.47, 9.70] | 9.61 [9.47, 9.70] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.61 | 9.60 |
| dop_50 | 9.23 [9.09, 9.38] | 9.23 [9.09, 9.38] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.23 | 9.24 |
| dop_500 | 12.63 [11.96, 12.90] | 12.63 [11.96, 12.90] | 11.75 [11.47, 12.05] | 10.13 [9.93, 10.29] | 10.12 [9.93, 10.29] | 10.12 [9.93, 10.29] | 12.63 | 10.12 |
| ds_1000ns | 8.60 [8.43, 8.71] | 8.60 [8.43, 8.71] | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] | 8.60 | 8.65 |
| ds_100ns | 10.12 [9.92, 10.23] | 10.12 [9.92, 10.23] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.12 | 10.15 |
| ds_30ns | 10.04 [9.77, 10.28] | 10.04 [9.77, 10.28] | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.11 [9.83, 10.37] | 10.04 | 10.11 |
| mod_QPSK | 3.24 [2.95, 3.58] | 3.25 [2.95, 3.60] | 3.93 [3.47, 4.11] | 3.93 [3.47, 4.11] | 3.93 [3.47, 4.11] | 3.93 [3.47, 4.11] | 3.24 | 3.93 |
| I1a | 9.32 [8.97, 9.57] | 9.32 [8.97, 9.57] | 9.85 [9.71, 10.04] | 9.86 [9.71, 10.06] | 9.86 [9.71, 10.06] | 9.86 [9.71, 10.06] | 9.32 | 9.86 |
| I1b | none | none | none | none | none | none | none | none |
| I2a | 9.06 [8.85, 9.54] | 9.06 [8.85, 9.54] | 9.76 [9.66, 9.87] | 9.85 [9.76, 9.99] | 9.85 [9.76, 9.99] | 9.85 [9.76, 9.99] | 9.06 | 9.85 |
| I2b | 14.85 [14.73, 15.04] | 14.85 [14.73, 15.04] | 16.86 [16.71, 17.22] | none | none | none | 14.85 | none |
| I3a | none | none | none | none | none | none | none | none |
| I3b | none | none | none | none | none | none | none | none |
| I4a | 9.83 [9.45, 10.11] | 9.83 [9.45, 10.11] | 9.71 [9.44, 10.04] | 9.71 [9.44, 10.04] | 9.71 [9.44, 10.04] | 9.71 [9.44, 10.04] | 9.83 | 9.71 |
| I4b | none | none | none | none | none | none | none | none |
| I2a, original pre-registered definition | 9.03 [8.84, 9.52] | 9.03 [8.84, 9.52] | 9.03 [8.84, 9.52] | 9.57+ [8.95, 9.65] | none | none | 9.03 | none |

"+" marks a crossing whose +/-2 dB window is not fully simulated (original I2a at tau 0.10 only). No new points were added, as requested. "none" means no crossing on the saved grid.

### I4. Ensembles: SNR at 10% BLER (dB)

| Scenario | OR (LS) | AND (LS) | OR (LMMSE) | AND (LMMSE) | R5c (LS) | R5c (LMMSE) |
|---|---|---|---|---|---|---|
| C1 | 11.17 [10.96, 11.33] | 10.83 [10.66, 11.05] | 10.27 [10.05, 10.52] | 10.06 [9.87, 10.21] | 11.16 | 10.23 |
| C2 | 10.55 [9.99, 10.72] | 9.90 [9.77, 10.15] | 9.89 [9.75, 10.17] | 9.62 [9.44, 9.75] | 10.55 | 9.89 |
| C3 | 9.56 [9.33, 9.67] | 11.61 [11.40, 11.78] | 9.56 [9.33, 9.67] | 10.13 [9.94, 10.31] | 9.56 | 9.56 |
| C4 | 3.82 [3.70, 3.98] | 6.65 [6.48, 6.78] | 3.81 [3.68, 3.96] | 3.81 [3.67, 3.97] | 3.82 | 3.79 |
| C5 | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.77 [7.74, 7.81] | 7.77 | 7.77 |
| C6 | 11.86 [11.44, 12.31] | 18.11 [17.00, 18.67] | 11.84 [11.43, 12.26] | 15.78 [14.96, 16.76] | 11.92 | 11.84 |
| baseline | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.25 [8.98, 9.52] | 9.23 [8.97, 9.50] | 9.25 | 9.23 |
| chan_CDLB | 9.91 [9.74, 10.10] | 9.93 [9.75, 10.11] | 9.91 [9.74, 10.10] | 9.92 [9.75, 10.10] | 9.93 | 9.92 |
| chan_CDLD | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 [4.25, 4.43] | 4.33 | 4.33 |
| chan_TDLB | 10.84 [10.74, 10.98] | 10.88 [10.77, 11.03] | 10.84 [10.74, 10.98] | 10.84 [10.74, 10.99] | 10.88 | 10.84 |
| chan_TDLC | 11.05 [10.88, 11.23] | 11.09 [10.90, 11.28] | 11.05 [10.88, 11.23] | 11.05 [10.88, 11.21] | 11.09 | 11.05 |
| chan_TDLD | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.28 [8.23, 8.35] | 8.29 [8.23, 8.35] | 8.28 | 8.29 |
| chan_TDLE | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.61 [7.57, 7.63] | 7.61 | 7.61 |
| dmrs_0 | 9.79 [9.66, 9.98] | 9.79 [9.65, 9.98] | 9.79 [9.66, 9.98] | 9.79 [9.65, 9.98] | 9.79 | 9.79 |
| dmrs_2 | 9.92 [9.78, 10.13] | 9.67 [9.48, 9.81] | 9.60 [9.42, 9.72] | 9.25 [8.97, 9.53] | 9.89 | 9.58 |
| dop_200 | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.48, 9.68] | 9.60 [9.49, 9.68] | 9.60 | 9.60 |
| dop_50 | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.07, 9.40] | 9.24 [9.08, 9.41] | 9.24 | 9.24 |
| dop_500 | 10.12 [9.93, 10.29] | 13.81 [13.39, 14.70] | 10.12 [9.93, 10.29] | 11.75 [11.47, 12.05] | 10.12 | 10.12 |
| ds_1000ns | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] | 8.65 [8.49, 8.77] | 8.65 | 8.65 |
| ds_100ns | 10.15 [10.00, 10.26] | 10.16 [10.01, 10.29] | 10.15 [10.00, 10.26] | 10.15 [10.00, 10.26] | 10.16 | 10.15 |
| ds_30ns | 10.11 [9.83, 10.37] | 10.13 [9.85, 10.40] | 10.11 [9.83, 10.37] | 10.07 [9.80, 10.33] | 10.13 | 10.07 |
| mod_QPSK | 3.93 [3.47, 4.11] | 3.89 [3.46, 4.10] | 3.93 [3.47, 4.11] | 3.88 [3.46, 4.09] | 3.89 | 3.88 |
| I1a | 9.86 [9.71, 10.06] | 9.87 [9.71, 10.07] | 9.86 [9.71, 10.06] | 9.78 [9.65, 9.93] | 9.88 | 9.78 |
| I1b | none | none | none | none | none | none |
| I2a | 9.85 [9.76, 9.99] | 9.96 [9.84, 10.20] | 9.81 [9.72, 9.93] | 9.55 [9.36, 9.64] | 9.95 | 9.61 |
| I2b | 21.50 [20.70, 23.19] | none | 16.96 [16.82, 17.84] | 14.94 [14.81, 15.21] | none | 15.24 |
| I3a | none | none | none | none | none | none |
| I3b | none | none | none | none | none | none |
| I4a | 9.71 [9.44, 10.04] | 9.74 [9.45, 10.05] | 9.71 [9.44, 10.04] | 9.71 [9.44, 10.04] | 9.72 | 9.71 |
| I4b | none | none | none | none | none | none |
| I2a, original pre-registered definition | 20.33 [20.16, 20.55] | 20.35 [20.20, 20.56] | 9.06 [8.85, 9.53] | 9.03 [8.84, 9.52] | 20.33 | 9.06 |

### I5. Operating points: rollback / harmful rollback / false trust (% of slots)

Each entry starts with the SNR (dB) used. An asterisk means that the rule has no crossing; the value is then at the highest simulated SNR.

R5, LS fallback:

| Scenario | tau 0.01 | tau 0.02 | tau 0.05 | tau 0.10 | tau 0.20 | tau 0.50 |
|---|---|---|---|---|---|---|
| C1 | 11: 99.9 / 0.0 / 0.0 | 11: 99.3 / 0.0 / 0.0 | 11: 94.0 / 0.0 / 0.1 | 13*: 42.5 / 0.0 / 48.4 | 13*: 0.1 / 0.0 / 88.3 | 13*: 0.0 / 0.0 / 88.3 |
| C2 | 10: 99.8 / 0.0 / 0.0 | 10: 98.9 / 0.0 / 0.0 | 10: 89.5 / 0.0 / 0.0 | 12.5*: 38.4 / 0.0 / 44.2 | 12.5*: 0.0 / 0.0 / 80.2 | 12.5*: 0.0 / 0.0 / 80.2 |
| C3 | 12: 94.3 / 7.8 / 0.0 | 12: 83.5 / 7.8 / 0.0 | 11.5: 20.1 / 8.4 / 0.0 | 9.5: 0.9 / 0.0 / 0.0 | 9.5: 0.2 / 0.0 / 0.0 | 9.5: 0.0 / 0.0 / 0.0 |
| C4 | 6.5: 31.6 / 9.4 / 0.0 | 6.5: 18.5 / 9.4 / 0.0 | 6.5: 11.6 / 9.3 / 0.0 | 6: 11.3 / 8.7 / 0.0 | 4: 2.5 / 1.4 / 0.0 | 4: 0.0 / 0.0 / 0.0 |
| C5 | 8: 100.0 / 4.8 / 0.0 | 8: 99.2 / 4.8 / 0.0 | 8: 0.0 / 0.0 / 0.4 | 8: 0.0 / 0.0 / 0.4 | 8: 0.0 / 0.0 / 0.4 | 8: 0.0 / 0.0 / 0.4 |
| C6 | 18.5: 62.7 / 9.0 / 0.0 | 18.5: 41.5 / 9.0 / 0.0 | 18: 13.7 / 9.2 / 0.0 | 12.5: 4.8 / 1.3 / 0.0 | 12: 0.6 / 0.0 / 0.0 | 12: 0.0 / 0.0 / 0.0 |
| baseline | 10: 48.5 / 1.9 / 0.0 | 10: 23.6 / 1.9 / 0.0 | 9.5: 2.6 / 0.0 / 0.0 | 9.5: 0.1 / 0.0 / 0.0 | 9.5: 0.0 / 0.0 / 0.0 | 9.5: 0.0 / 0.0 / 0.0 |
| chan_CDLB | 10.5: 53.6 / 1.7 / 0.0 | 10.5: 27.8 / 1.7 / 0.0 | 10: 3.5 / 0.0 / 0.0 | 10: 0.0 / 0.0 / 0.0 | 10: 0.0 / 0.0 / 0.0 | 10: 0.0 / 0.0 / 0.0 |
| chan_CDLD | 4.5: 92.2 / 1.7 / 0.0 | 4.5: 42.0 / 1.7 / 0.0 | 4.5: 0.1 / 0.0 / 0.4 | 4.5: 0.0 / 0.0 / 0.4 | 4.5: 0.0 / 0.0 / 0.4 | 4.5: 0.0 / 0.0 / 0.4 |
| chan_TDLB | 11: 77.5 / 2.5 / 0.0 | 11: 44.2 / 2.5 / 0.0 | 11: 3.1 / 0.0 / 0.1 | 11: 0.1 / 0.0 / 0.1 | 11: 0.0 / 0.0 / 0.1 | 11: 0.0 / 0.0 / 0.1 |
| chan_TDLC | 11.5: 71.5 / 1.9 / 0.0 | 11.5: 37.6 / 1.9 / 0.0 | 11: 3.8 / 0.0 / 0.0 | 11: 0.0 / 0.0 / 0.0 | 11: 0.0 / 0.0 / 0.0 | 11: 0.0 / 0.0 / 0.0 |
| chan_TDLD | 8.5: 99.4 / 5.3 / 0.0 | 8.5: 61.6 / 5.3 / 0.0 | 8.5: 0.1 / 0.0 / 0.1 | 8.5: 0.0 / 0.0 / 0.1 | 8.5: 0.0 / 0.0 / 0.1 | 8.5: 0.0 / 0.0 / 0.1 |
| chan_TDLE | 8: 100.0 / 4.6 / 0.0 | 8: 93.3 / 4.6 / 0.0 | 7.5: 0.0 / 0.0 / 0.5 | 7.5: 0.0 / 0.0 / 0.5 | 7.5: 0.0 / 0.0 / 0.5 | 7.5: 0.0 / 0.0 / 0.5 |
| dmrs_0 | 10: 57.5 / 0.8 / 0.0 | 10: 30.8 / 0.8 / 0.0 | 10: 4.2 / 0.0 / 0.1 | 10: 0.1 / 0.0 / 0.1 | 10: 0.0 / 0.0 / 0.1 | 10: 0.0 / 0.0 / 0.1 |
| dmrs_2 | 9.5: 99.8 / 0.0 / 0.0 | 9.5: 99.3 / 0.0 / 0.0 | 9.5: 94.5 / 0.0 / 0.1 | 11.5*: 55.9 / 0.0 / 33.2 | 11.5*: 0.8 / 0.0 / 84.9 | 11.5*: 0.0 / 0.0 / 85.4 |
| dop_200 | 9.5: 53.6 / 1.8 / 0.0 | 9.5: 28.9 / 1.8 / 0.0 | 9.5: 4.8 / 0.0 / 0.0 | 9.5: 1.8 / 0.0 / 0.0 | 9.5: 0.0 / 0.0 / 0.0 | 9.5: 0.0 / 0.0 / 0.0 |
| dop_50 | 9.5: 52.3 / 1.1 / 0.0 | 9.5: 27.3 / 1.1 / 0.0 | 9: 5.1 / 0.0 / 0.0 | 9: 0.1 / 0.0 / 0.0 | 9: 0.0 / 0.0 / 0.0 | 9: 0.0 / 0.0 / 0.0 |
| dop_500 | 15: 83.5 / 8.5 / 0.0 | 15: 63.7 / 8.5 / 0.0 | 14: 16.0 / 8.5 / 0.0 | 10: 1.7 / 0.1 / 0.0 | 10: 0.4 / 0.0 / 0.0 | 10: 0.0 / 0.0 / 0.0 |
| ds_1000ns | 9: 66.9 / 1.5 / 0.0 | 9: 33.7 / 1.5 / 0.0 | 8.5: 3.6 / 0.0 / 0.3 | 8.5: 0.1 / 0.0 / 0.3 | 8.5: 0.0 / 0.0 / 0.3 | 8.5: 0.0 / 0.0 / 0.3 |
| ds_100ns | 10.5: 32.4 / 1.3 / 0.0 | 10.5: 17.8 / 1.3 / 0.0 | 10: 6.2 / 0.0 / 0.0 | 10: 0.2 / 0.0 / 0.0 | 10: 0.0 / 0.0 / 0.0 | 10: 0.0 / 0.0 / 0.0 |
| ds_30ns | 10.5: 30.6 / 1.1 / 0.0 | 10.5: 18.1 / 1.1 / 0.0 | 10: 5.5 / 0.0 / 0.0 | 10: 0.7 / 0.0 / 0.0 | 10: 0.1 / 0.0 / 0.0 | 10: 0.0 / 0.0 / 0.0 |
| mod_QPSK | 3.5: 42.4 / 0.0 / 0.0 | 3.5: 20.4 / 0.0 / 0.1 | 4: 2.1 / 0.0 / 1.4 | 4: 0.1 / 0.0 / 1.4 | 4: 0.0 / 0.0 / 1.4 | 4: 0.0 / 0.0 / 1.4 |
| I1a | 10: 87.6 / 0.7 / 0.0 | 10: 50.8 / 0.7 / 0.0 | 10: 4.9 / 0.0 / 0.5 | 10: 1.8 / 0.0 / 0.6 | 10: 0.0 / 0.0 / 0.6 | 10: 0.0 / 0.0 / 0.6 |
| I1b | 30*: 100.0 / 0.0 / 0.0 | 30*: 100.0 / 0.0 / 0.0 | 30*: 100.0 / 0.0 / 0.0 | 30*: 100.0 / 0.0 / 0.0 | 30*: 100.0 / 0.0 / 0.0 | 30*: 0.0 / 0.0 / 0.0 |
| I2a | 11.5: 69.1 / 5.2 / 0.0 | 11: 33.7 / 5.2 / 0.0 | 10: 4.5 / 0.1 / 0.4 | 10: 0.3 / 0.0 / 0.4 | 10: 0.0 / 0.0 / 0.4 | 10: 0.0 / 0.0 / 0.4 |
| I2b | 30*: 100.0 / 9.8 / 0.0 | 30*: 99.4 / 9.8 / 0.0 | 23: 32.2 / 1.5 / 0.1 | 30*: 0.0 / 0.0 / 12.2 | 30*: 0.0 / 0.0 / 12.2 | 30*: 0.0 / 0.0 / 12.2 |
| I3a | 30*: 97.0 / 39.2 / 0.0 | 30*: 86.7 / 36.8 / 0.0 | 30*: 44.5 / 20.1 / 0.1 | 30*: 8.5 / 2.9 / 0.1 | 30*: 0.4 / 0.1 / 0.1 | 30*: 0.0 / 0.0 / 0.1 |
| I3b | 30*: 100.0 / 0.2 / 0.0 | 30*: 100.0 / 0.2 / 0.0 | 30*: 87.2 / 0.1 / 0.0 | 30*: 48.1 / 0.1 / 0.0 | 30*: 15.2 / 0.0 / 0.0 | 30*: 0.0 / 0.0 / 0.0 |
| I4a | 10.5: 56.2 / 1.7 / 0.0 | 10.5: 27.2 / 1.7 / 0.0 | 9.5: 4.8 / 0.1 / 0.0 | 9.5: 0.0 / 0.0 / 0.0 | 9.5: 0.0 / 0.0 / 0.0 | 9.5: 0.0 / 0.0 / 0.0 |
| I4b | 30*: 100.0 / 61.7 / 0.0 | 30*: 67.8 / 43.9 / 0.0 | 30*: 13.7 / 4.9 / 0.1 | 30*: 2.4 / 0.4 / 0.1 | 30*: 0.0 / 0.0 / 0.1 | 30*: 0.0 / 0.0 / 0.1 |
| I2a, original pre-registered definition | 20.5: 100.0 / 0.1 / 0.0 | 20.5: 100.0 / 0.1 / 0.0 | 20.5: 99.1 / 0.1 / 0.0 | 21.5: 95.2 / 0.4 / 3.3 | 30*: 64.9 / 0.0 / 33.5 | 30*: 0.0 / 0.0 / 98.4 |

R5, LMMSE fallback:

| Scenario | tau 0.01 | tau 0.02 | tau 0.05 | tau 0.10 | tau 0.20 | tau 0.50 |
|---|---|---|---|---|---|---|
| C1 | 10: 99.9 / 0.0 / 0.0 | 10: 99.7 / 0.0 / 0.0 | 10: 95.0 / 0.0 / 0.2 | 13*: 39.5 / 0.0 / 51.4 | 13*: 0.1 / 0.0 / 89.8 | 13*: 0.0 / 0.0 / 89.8 |
| C2 | 9.5: 99.9 / 0.0 / 0.0 | 9.5: 99.1 / 0.0 / 0.0 | 9.5: 92.3 / 0.0 / 0.1 | 12.5*: 37.7 / 0.0 / 44.8 | 12.5*: 0.0 / 0.0 / 80.8 | 12.5*: 0.0 / 0.0 / 80.8 |
| C3 | 10.5: 92.0 / 5.1 / 0.0 | 10.5: 71.3 / 5.1 / 0.0 | 10: 12.0 / 3.9 / 0.0 | 9.5: 0.1 / 0.0 / 0.0 | 9.5: 0.0 / 0.0 / 0.0 | 9.5: 0.0 / 0.0 / 0.0 |
| C4 | 3.5: 61.8 / 0.4 / 0.0 | 3.5: 36.5 / 0.4 / 0.0 | 4: 5.2 / 0.1 / 0.9 | 4: 0.2 / 0.0 / 0.9 | 4: 0.0 / 0.0 / 0.9 | 4: 0.0 / 0.0 / 0.9 |
| C5 | 8: 100.0 / 2.8 / 0.0 | 8: 93.6 / 2.8 / 0.0 | 8: 0.0 / 0.0 / 1.2 | 8: 0.0 / 0.0 / 1.2 | 8: 0.0 / 0.0 / 1.2 | 8: 0.0 / 0.0 / 1.2 |
| C6 | 16.5: 32.2 / 8.6 / 0.0 | 16.5: 23.6 / 8.6 / 0.0 | 16: 12.6 / 7.6 / 0.0 | 12.5: 4.5 / 1.4 / 0.1 | 12: 0.1 / 0.0 / 0.0 | 12: 0.0 / 0.0 / 0.0 |
| baseline | 9: 50.5 / 0.5 / 0.0 | 9: 22.7 / 0.5 / 0.0 | 9.5: 1.8 / 0.0 / 0.3 | 9.5: 0.1 / 0.0 / 0.3 | 9.5: 0.0 / 0.0 / 0.3 | 9.5: 0.0 / 0.0 / 0.3 |
| chan_CDLB | 10: 54.0 / 0.8 / 0.0 | 10: 26.7 / 0.8 / 0.0 | 10: 2.3 / 0.0 / 0.1 | 10: 0.0 / 0.0 / 0.1 | 10: 0.0 / 0.0 / 0.1 | 10: 0.0 / 0.0 / 0.1 |
| chan_CDLD | 4.5: 86.7 / 0.8 / 0.0 | 4.5: 28.7 / 0.8 / 0.0 | 4.5: 0.1 / 0.0 / 1.2 | 4.5: 0.0 / 0.0 / 1.2 | 4.5: 0.0 / 0.0 / 1.2 | 4.5: 0.0 / 0.0 / 1.2 |
| chan_TDLB | 11: 71.2 / 0.7 / 0.0 | 11: 36.4 / 0.7 / 0.0 | 11: 2.7 / 0.0 / 0.4 | 11: 0.1 / 0.0 / 0.4 | 11: 0.0 / 0.0 / 0.4 | 11: 0.0 / 0.0 / 0.4 |
| chan_TDLC | 11: 71.5 / 0.5 / 0.0 | 11: 37.4 / 0.5 / 0.0 | 11: 2.9 / 0.0 / 0.4 | 11: 0.0 / 0.0 / 0.4 | 11: 0.0 / 0.0 / 0.4 | 11: 0.0 / 0.0 / 0.4 |
| chan_TDLD | 8.5: 97.9 / 2.9 / 0.0 | 8.5: 45.5 / 2.9 / 0.0 | 8.5: 0.1 / 0.0 / 0.2 | 8.5: 0.0 / 0.0 / 0.2 | 8.5: 0.0 / 0.0 / 0.2 | 8.5: 0.0 / 0.0 / 0.2 |
| chan_TDLE | 7.5: 100.0 / 6.9 / 0.0 | 7.5: 87.2 / 6.9 / 0.0 | 7.5: 0.0 / 0.0 / 1.5 | 7.5: 0.0 / 0.0 / 1.5 | 7.5: 0.0 / 0.0 / 1.5 | 7.5: 0.0 / 0.0 / 1.5 |
| dmrs_0 | 9.5: 59.4 / 0.2 / 0.0 | 9.5: 30.8 / 0.2 / 0.0 | 10: 1.9 / 0.0 / 0.4 | 10: 0.1 / 0.0 / 0.4 | 10: 0.0 / 0.0 / 0.4 | 10: 0.0 / 0.0 / 0.4 |
| dmrs_2 | 9: 100.0 / 0.0 / 0.0 | 9: 99.4 / 0.0 / 0.0 | 9.5: 94.5 / 0.0 / 0.1 | 11.5*: 55.5 / 0.0 / 33.7 | 11.5*: 0.9 / 0.0 / 85.5 | 11.5*: 0.0 / 0.0 / 86.1 |
| dop_200 | 9.5: 47.4 / 0.5 / 0.0 | 9.5: 22.4 / 0.5 / 0.0 | 9.5: 2.5 / 0.0 / 0.4 | 9.5: 0.1 / 0.0 / 0.4 | 9.5: 0.0 / 0.0 / 0.4 | 9.5: 0.0 / 0.0 / 0.4 |
| dop_50 | 9: 50.4 / 0.4 / 0.0 | 9: 24.7 / 0.4 / 0.0 | 9: 2.8 / 0.0 / 0.4 | 9: 0.1 / 0.0 / 0.4 | 9: 0.0 / 0.0 / 0.4 | 9: 0.0 / 0.0 / 0.4 |
| dop_500 | 12.5: 69.0 / 7.8 / 0.0 | 12.5: 43.9 / 7.8 / 0.0 | 12: 10.3 / 5.9 / 0.0 | 10: 0.2 / 0.1 / 0.1 | 10: 0.0 / 0.0 / 0.1 | 10: 0.0 / 0.0 / 0.1 |
| ds_1000ns | 8.5: 69.2 / 0.4 / 0.0 | 8.5: 36.4 / 0.4 / 0.0 | 8.5: 2.8 / 0.0 / 0.9 | 8.5: 0.1 / 0.0 / 0.9 | 8.5: 0.0 / 0.0 / 0.9 | 8.5: 0.0 / 0.0 / 0.9 |
| ds_100ns | 10: 33.2 / 0.0 / 0.0 | 10: 17.7 / 0.0 / 0.0 | 10: 3.4 / 0.0 / 0.2 | 10: 0.2 / 0.0 / 0.2 | 10: 0.0 / 0.0 / 0.2 | 10: 0.0 / 0.0 / 0.2 |
| ds_30ns | 10: 31.0 / 0.1 / 0.0 | 10: 16.2 / 0.1 / 0.0 | 10: 3.2 / 0.0 / 0.4 | 10: 0.6 / 0.0 / 0.4 | 10: 0.1 / 0.0 / 0.4 | 10: 0.0 / 0.0 / 0.4 |
| mod_QPSK | 3: 40.6 / 0.0 / 0.0 | 3: 19.2 / 0.0 / 0.0 | 4: 2.3 / 0.0 / 1.7 | 4: 0.1 / 0.0 / 1.7 | 4: 0.0 / 0.0 / 1.7 | 4: 0.0 / 0.0 / 1.7 |
| I1a | 9.5: 85.2 / 0.0 / 0.0 | 9.5: 48.1 / 0.0 / 0.0 | 10: 2.9 / 0.0 / 2.5 | 10: 0.0 / 0.0 / 2.6 | 10: 0.0 / 0.0 / 2.6 | 10: 0.0 / 0.0 / 2.6 |
| I1b | 30*: 100.0 / 0.0 / 0.0 | 30*: 100.0 / 0.0 / 0.0 | 30*: 100.0 / 0.0 / 0.0 | 30*: 100.0 / 0.0 / 0.0 | 30*: 100.0 / 0.0 / 0.0 | 30*: 0.0 / 0.0 / 0.0 |
| I2a | 9: 90.6 / 0.0 / 0.0 | 9: 54.2 / 0.0 / 0.0 | 10: 4.6 / 0.0 / 2.9 | 10: 0.1 / 0.0 / 3.6 | 10: 0.0 / 0.0 / 3.6 | 10: 0.0 / 0.0 / 3.6 |
| I2b | 15: 100.0 / 0.3 / 0.0 | 15: 100.0 / 0.3 / 0.0 | 17: 34.8 / 0.1 / 4.6 | 30*: 0.1 / 0.0 / 17.9 | 30*: 0.0 / 0.0 / 17.9 | 30*: 0.0 / 0.0 / 17.9 |
| I3a | 30*: 96.2 / 37.8 / 0.0 | 30*: 84.9 / 35.1 / 0.0 | 30*: 42.1 / 18.6 / 0.2 | 30*: 8.0 / 2.9 / 0.3 | 30*: 0.4 / 0.1 / 0.3 | 30*: 0.0 / 0.0 / 0.3 |
| I3b | 30*: 100.0 / 0.2 / 0.0 | 30*: 100.0 / 0.2 / 0.0 | 30*: 83.8 / 0.1 / 0.0 | 30*: 43.6 / 0.1 / 0.0 | 30*: 11.7 / 0.0 / 0.0 | 30*: 0.0 / 0.0 / 0.0 |
| I4a | 10: 53.5 / 0.7 / 0.0 | 10: 23.8 / 0.7 / 0.0 | 9.5: 2.8 / 0.0 / 0.4 | 9.5: 0.0 / 0.0 / 0.4 | 9.5: 0.0 / 0.0 / 0.4 | 9.5: 0.0 / 0.0 / 0.4 |
| I4b | 30*: 99.8 / 56.3 / 0.0 | 30*: 44.9 / 26.9 / 0.2 | 30*: 13.2 / 4.8 / 0.2 | 30*: 2.1 / 0.3 / 0.2 | 30*: 0.0 / 0.0 / 0.2 | 30*: 0.0 / 0.0 / 0.2 |
| I2a, original pre-registered definition | 9: 100.0 / 0.0 / 0.0 | 9: 100.0 / 0.0 / 0.0 | 9: 100.0 / 0.0 / 0.0 | 9.5: 98.4 / 0.0 / 1.6 | 30*: 64.9 / 0.0 / 33.5 | 30*: 0.0 / 0.0 / 98.4 |

Ensembles:

| Scenario | OR (LS) | AND (LS) | OR (LMMSE) | AND (LMMSE) |
|---|---|---|---|---|
| C1 | 11: 91.9 / 0.0 / 1.9 | 11: 99.4 / 0.0 / 0.0 | 10.5: 92.4 / 0.0 / 1.2 | 10: 99.7 / 0.0 / 0.1 |
| C2 | 10.5: 87.2 / 0.0 / 2.0 | 10: 99.0 / 0.0 / 0.0 | 10: 86.9 / 0.0 / 1.8 | 9.5: 98.9 / 0.0 / 0.1 |
| C3 | 9.5: 1.2 / 0.0 / 0.0 | 11.5: 20.2 / 8.4 / 0.0 | 9.5: 1.1 / 0.0 / 0.0 | 10: 12.4 / 3.9 / 0.0 |
| C4 | 4: 1.4 / 0.1 / 0.0 | 6.5: 24.9 / 9.3 / 0.0 | 4: 1.1 / 0.0 / 0.9 | 4: 14.8 / 0.1 / 0.7 |
| C5 | 8: 0.0 / 0.0 / 0.4 | 8: 0.2 / 0.1 / 0.4 | 8: 0.0 / 0.0 / 1.2 | 8: 0.8 / 0.1 / 1.2 |
| C6 | 12: 3.4 / 0.1 / 0.0 | 18: 14.3 / 9.2 / 0.0 | 12: 3.0 / 0.0 / 0.0 | 16: 31.9 / 7.6 / 0.0 |
| baseline | 9.5: 1.0 / 0.0 / 0.0 | 9.5: 7.8 / 0.0 / 0.0 | 9.5: 0.9 / 0.0 / 0.3 | 9: 10.5 / 0.0 / 0.6 |
| chan_CDLB | 10: 1.6 / 0.0 / 0.0 | 10: 8.0 / 0.1 / 0.0 | 10: 1.1 / 0.0 / 0.1 | 10: 8.9 / 0.1 / 0.1 |
| chan_CDLD | 4.5: 0.0 / 0.0 / 0.4 | 4.5: 0.3 / 0.0 / 0.4 | 4.5: 0.0 / 0.0 / 1.2 | 4.5: 0.4 / 0.0 / 1.2 |
| chan_TDLB | 11: 1.7 / 0.0 / 0.1 | 11: 7.7 / 0.4 / 0.1 | 11: 1.8 / 0.0 / 0.4 | 11: 10.1 / 0.1 / 0.2 |
| chan_TDLC | 11: 1.6 / 0.0 / 0.0 | 11: 7.6 / 0.1 / 0.0 | 11: 1.8 / 0.0 / 0.4 | 11: 10.9 / 0.1 / 0.3 |
| chan_TDLD | 8.5: 0.0 / 0.0 / 0.1 | 8.5: 0.8 / 0.0 / 0.1 | 8.5: 0.0 / 0.0 / 0.2 | 8.5: 1.1 / 0.1 / 0.2 |
| chan_TDLE | 7.5: 0.0 / 0.0 / 0.5 | 7.5: 0.1 / 0.0 / 0.5 | 7.5: 0.0 / 0.0 / 1.5 | 7.5: 0.4 / 0.0 / 1.5 |
| dmrs_0 | 10: 1.2 / 0.0 / 0.1 | 10: 30.4 / 0.0 / 0.1 | 10: 0.9 / 0.0 / 0.4 | 10: 34.3 / 0.0 / 0.4 |
| dmrs_2 | 10: 91.9 / 0.0 / 1.6 | 9.5: 99.6 / 0.0 / 0.0 | 9.5: 92.4 / 0.0 / 1.8 | 9: 99.6 / 0.0 / 0.0 |
| dop_200 | 9.5: 2.4 / 0.0 / 0.0 | 9.5: 7.0 / 0.0 / 0.0 | 9.5: 1.2 / 0.0 / 0.4 | 9.5: 8.1 / 0.1 / 0.4 |
| dop_50 | 9: 1.1 / 0.0 / 0.0 | 9: 8.3 / 0.0 / 0.0 | 9: 0.9 / 0.0 / 0.4 | 9: 9.8 / 0.1 / 0.4 |
| dop_500 | 10: 2.1 / 0.0 / 0.0 | 14: 16.2 / 8.5 / 0.0 | 10: 1.4 / 0.0 / 0.1 | 12: 12.2 / 5.9 / 0.0 |
| ds_1000ns | 8.5: 1.1 / 0.0 / 0.3 | 8.5: 5.4 / 0.0 / 0.3 | 8.5: 0.9 / 0.0 / 0.9 | 8.5: 4.9 / 0.0 / 0.9 |
| ds_100ns | 10: 2.9 / 0.0 / 0.0 | 10: 24.5 / 0.1 / 0.0 | 10: 1.8 / 0.0 / 0.2 | 10: 33.3 / 0.0 / 0.2 |
| ds_30ns | 10: 2.5 / 0.0 / 0.0 | 10: 31.1 / 0.1 / 0.0 | 10: 1.6 / 0.0 / 0.4 | 10: 41.6 / 0.0 / 0.2 |
| mod_QPSK | 4: 0.6 / 0.0 / 1.4 | 4: 10.2 / 0.0 / 1.2 | 4: 0.8 / 0.0 / 1.7 | 4: 14.3 / 0.0 / 1.5 |
| I1a | 10: 2.5 / 0.0 / 0.6 | 10: 40.8 / 0.1 / 0.5 | 10: 1.4 / 0.0 / 2.6 | 10: 64.1 / 0.0 / 1.9 |
| I1b | 30*: 10.3 / 0.0 / 0.0 | 30*: 100.0 / 0.0 / 0.0 | 30*: 82.2 / 0.0 / 0.0 | 30*: 100.0 / 0.0 / 0.0 |
| I2a | 10: 2.2 / 0.0 / 0.4 | 10: 40.6 / 1.1 / 0.2 | 10: 3.1 / 0.0 / 3.2 | 9.5: 78.8 / 0.0 / 1.4 |
| I2b | 21.5: 31.4 / 1.0 / 0.7 | 30*: 75.0 / 7.6 / 0.0 | 17: 32.8 / 0.1 / 5.2 | 15: 94.5 / 0.2 / 0.7 |
| I3a | 30*: 14.4 / 3.9 / 0.1 | 30*: 56.4 / 24.1 / 0.1 | 30*: 16.2 / 4.9 / 0.2 | 30*: 56.3 / 23.4 / 0.1 |
| I3b | 30*: 32.0 / 0.0 / 0.0 | 30*: 91.5 / 0.1 / 0.0 | 30*: 50.9 / 0.0 / 0.0 | 30*: 89.8 / 0.1 / 0.0 |
| I4a | 9.5: 1.2 / 0.0 / 0.0 | 9.5: 10.1 / 0.1 / 0.0 | 9.5: 0.9 / 0.0 / 0.4 | 9.5: 12.4 / 0.0 / 0.4 |
| I4b | 30*: 1.3 / 0.0 / 0.1 | 30*: 69.0 / 51.5 / 0.1 | 30*: 1.2 / 0.0 / 0.2 | 30*: 66.9 / 46.9 / 0.2 |
| I2a, original pre-registered definition | 20.5: 95.5 / 0.0 / 0.0 | 20.5: 100.0 / 0.1 / 0.0 | 9: 100.0 / 0.0 / 0.1 | 9: 100.0 / 0.0 / 0.0 |

## 1. Environment

| Item | Value |
|---|---|
| Workstation | Lenovo ThinkStation P920 (30BCS0NX00) |
| CPU | 2 x Intel Xeon Silver 4210, 2.20 GHz, 10 cores each (20 cores, 40 threads) |
| RAM | 255.6 GB |
| GPU | NVIDIA Quadro RTX 6000, 24 GB, compute capability 7.5, also driving the desktop display |
| NVIDIA driver | 581.15 (nvidia-smi reports CUDA 13.0; MATLAB uses CUDA toolkit 12.8) |
| OS | Windows 11 Pro for Workstations, 10.0.26200 |
| MATLAB | R2026a Update 2 (26.1.0.3251617), 20 computational threads |
| Toolboxes | 5G, Communications, DSP System, Signal Processing, Deep Learning and Parallel Computing confirmed |

## 2. L0: reproduction of the earlier GPU numbers

`session5b_latency_gpu.m` was not found under that name. The script used is `untitled2.mlx`, whose header reads `session5_full_gpu_v4.m`. It writes the same result file name, fields and 100 repetitions, and the saved file's means equal Table III. Only its output folder and log name were changed, to avoid overwriting the original results.

| Component (mean, ms) | Paper | Rerun |
|---|---|---|
| R0 | 3.41 | 3.39 |
| R1 | 13.14 | 12.26 |
| R3 | 24.10 | 22.25 |
| Hard-disagreement detector | 0.18 | 0.18 |
| Confidence-vote detector | 0.78 | 0.74 |
| LDPC decode | 8.54 | 8.62 |
| Total R3 / R5 / R5c (sums) | 32.64 / 45.95 / 46.55 | 30.87 / 43.31 / 43.88 |

**Correction needed in the paper.** In this script only the R3 network runs on the GPU. R0, R1, both detectors and LDPC decoding receive ordinary CPU arrays. The 45.95 ms figure is therefore a mixed CPU/GPU serial sum, not an all-GPU total. No all-GPU measurement was found.

## 3. L1: method

- Same slot as the original: CDL-C, 300 ns, 5 Hz, 16-QAM, 8 dB, seed 42. The slot code is extracted unchanged. On this slot d = 0.0081, so R5 selects R3.
- 10 warmup and 100 timed repetitions in the main runs. `wait(gpuDevice)` precedes each timer start and follows each GPU forward pass.
- Each pipeline figure is one timer around the whole pipeline, from the received grid to the decoded block. No pipeline figure is a sum or a maximum of components.
- As in the original script, R3's input features are already built and on the GPU before timing starts. That cost is excluded from client-side R3 figures. The two-worker variant includes it as transfer cost.
- Every decoding item returned the transmitted block with CRC pass when checked once before timing.

Item names: `async` launches R3 and then runs R1 on the CPU; `proc2` runs R1 and R3 on two process workers; `procR1` runs R1 on one worker and R3 in the main process; `dec2` decodes both streams only; `CRC` is the full CRC-assisted pipeline.

## 4. L1: results

**Final run (decision of 18 December): mixed order, 10 warmup and 100 timed repetitions.** All MATLAB windows were closed, but one windowless MATLAB process was still listed when the test was launched. The Claude app, a browser window, Windows Settings and the NVIDIA overlay remained open, so this was a quiet PC, not one with every other program closed.

`raw_ms_single_mixed_subset_n100.csv`, 100 timed repetitions

| Item | mean | median | std | p95 | min | max | vs R3-only (mean) | vs R3-only (median) |
|---|---|---|---|---|---|---|---|---|
| R1_CPU | 12.96 | 12.93 | 1.08 | 14.48 | 10.91 | 19.66 |  |  |
| R3_GPU | 21.36 | 21.13 | 1.15 | 23.26 | 19.36 | 26.02 |  |  |
| det_R5 | 0.12 | 0.11 | 0.03 | 0.18 | 0.09 | 0.28 |  |  |
| det_R5c | 0.87 | 0.88 | 0.09 | 0.97 | 0.70 | 1.48 |  |  |
| LDPC_CPU | 8.48 | 8.42 | 0.87 | 9.86 | 7.17 | 11.08 |  |  |
| R3only | 29.98 | 29.84 | 1.57 | 32.95 | 26.90 | 34.29 |  |  |
| R5_serial | 42.93 | 42.87 | 1.91 | 45.99 | 39.67 | 48.76 | +43.2% | +43.7% |
| R5c_serial | 43.87 | 43.72 | 1.93 | 47.94 | 40.43 | 48.77 | +46.3% | +46.5% |
| R5_async | 39.87 | 39.14 | 2.30 | 43.96 | 36.38 | 47.84 | +33.0% | +31.2% |
| R5c_async | 40.51 | 39.91 | 2.14 | 44.61 | 37.26 | 48.15 | +35.1% | +33.8% |
| dec2_serial | 16.79 | 16.90 | 1.62 | 19.40 | 14.36 | 20.08 |  |  |
| CRC_serial | 51.26 | 51.01 | 2.43 | 56.21 | 46.97 | 57.53 | +71.0% | +71.0% |
| CRC_async_serialdec | 48.05 | 47.65 | 2.97 | 53.75 | 43.68 | 57.37 | +60.3% | +59.7% |

Measured overlapping R5 costs +33.0% in mean latency over R3-only (+31.2% in median). This run replaces the mixed-order n=30 column below, which it confirms.

| Pipeline (mean, ms) | Separate loops, n=100 | vs R3-only | Mixed order, n=30 | vs R3-only |
|---|---|---|---|---|
| R3-only | 26.85 | | 30.44 | |
| R5 serial | 43.59 | +62.3% | 43.49 | +42.9% |
| R5 concurrent (async) | 41.92 | +56.1% | 40.40 | +32.7% |
| R5c serial | 52.74 (median 44.20) | +96.4% (median +68.6%) | 43.91 | +44.3% |
| R5c concurrent (async) | 42.41 | +57.9% | 40.42 | +32.8% |
| CRC-assisted, serial | 58.98 | +119.7% | 51.65 | +69.7% |
| CRC-assisted, R1/R3 async, decodes serial | 51.12 | +90.4% | 49.67 | +63.2% |

The R5c serial mean in the separate loops is raised by outliers up to 503 ms. They are kept.

**The "<5% overhead" claim is not supported by any concurrent implementation measured here.** The best measured R5 overhead is +32.7% (mixed order) or +56.1% (separate loops).

### Which concurrency approach worked

1. **Asynchronous GPU launch: small real overlap.** It beat the serial pipeline by 1.7 ms (separate loops) and 3.1 ms (mixed order). The `predict` call returned only after a median 14.8 ms, against 16.7 ms for the complete R3 item, so R1 could start only near the end of the GPU work.
2. **`backgroundPool`: not possible.** MATLAB reports that `nrPUSCHDecode`, and the UL-SCH decoder, use MEX functions that are unsupported on thread-based workers.
3. **Process pool: works but slower than serial.** Two workers took 80.8 ms and R1 on one worker took 54.3 ms, against 42.5 ms for serial in the same session. Decoding both streams with one on a worker took 43.5 ms, against 16.3 ms one after the other.

These results describe this MATLAB implementation, not a bound on a dedicated real-time one.

### Compute overhead (separate from latency)

Extra CPU busy time per slot in the separate loops: R1 13.66 ms, plus 0.05 ms for the R5 detector or 0.85 ms for the R5c detector. The detector alone is small; R1 is nearly all of the added work.

### GPU versions

R1 and LDPC decoding both ran with GPU inputs, but slower than on the CPU: R1 17.5 against 13.7 ms, LDPC 14.5 against 8.6 ms. R3 on the CPU took 348.5 ms.

## 5. Measurement sensitivity

The first full run mixed all items in random order and gave unstable R3 times (median 46.7 ms, p95 386 ms). A repeat reproduced this. Removing R1-GPU, LDPC-GPU and R3-CPU from the mix restored stable times (R3 21.2 ms, std 1.3 ms). The preceding item did not explain the slowdown; the internal mechanism was not identified. The unstable runs are retained as `single_mixed_n100` and `single_mixed_n30` and are not used for conclusions.

R3 itself depends on run order (16.7 ms in its own loop, 21.2 ms mixed), which moves the overhead percentage. The paper should state the protocol and give the range or pick one protocol in advance.

## 6. Deviations from the handover

- MATLAB is R2026a; the paper's example was R2025b.
- Separate loops and a mixed-order run are reported; the original script interleaved components in a fixed order.
- The first mixed-order run had 5 warmup and 30 timed repetitions; the final one has 10 and 100.
- Other desktop programs were open during timing.
- One slot with one selection outcome was timed, as in the original. Rollback to R1 was not timed.

## 7. MathWorks example on this machine

The 6G Exploration Library add-on was installed on 18 December 2026 with the author's approval, and the AI-native receiver example fetched to `code/mathworks_example_R2026a/`.

- **Same network.** `DeepRx_2M.mat` from this example and `netR3` in `R5_init.mat` have identical weights (146 tensors, 1,232,516 parameters, maximum difference 0), identical state, and identical output on the test slot. Log: `results/lenovo/L0_repro/network_comparison.txt`.
- **Different helper files.** The R2026a example no longer includes `hGetFeaturesAndLabels.m`, `hGetAdditionalSystemParameters.m` or `hEvaluateLinkPerformance.m`, which the paper's scripts call. The paper's scripts therefore do not run against this version unchanged.
- **R2025b helpers obtained.** `hGetAdditionalSystemParameters.m` and `hGetFeaturesAndLabels.m` were downloaded unmodified from MathWorks' R2025b example address (mathworks.com) into `code/mathworks_example_R2025b/`. They set a dual-polarised receive array `[1 1 2 1 1]` and cell ID 0, overriding the scripts' `NCellID = 1`.
- **The latency slot differs.** The earlier latency script, and therefore L1, used `[1 2 1 1 1]` and cell ID 1. The paper should not say the latency slot uses exactly the benchmark configuration.
- **Training range stated in the example.** DMRS additional position 0 to 1, delay spread 10 to 300 ns, Doppler 0 to 500 Hz, channels CDL-B/C/D and TDL-B/C/D. Of the paper's scenarios, DMRS additional position 2, 1000 ns delay spread and TDL-E lie outside it.

## 8. Check against the paper's BLER results

`hGetFeaturesAndLabels_R5v2.m` was not found on either drive or in the author's Google Drive. `hGetFeaturesAndLabels_R5.m` has the same inputs and outputs, so it was used with one change: R3 runs on the GPU. Original seeds (scenario x 1000 + SNR index), 200 slots per point, 11 SNR points. `HARQEntity.m` came from the R2026a example.

| Scenario | SNR at 10% BLER, rerun (R0/R1/R3/R5, dB) | Paper | Mean rollback, rerun | Paper |
|---|---|---|---|---|
| Baseline | 6.33 / 6.35 / 6.36 / 6.36 | identical | 26.8% | **5.7%** |
| DMRS AddPos 0 | 6.34 / 6.36 / 6.43 / 6.43 | identical | 33.0% | **18.0%** |
| DMRS AddPos 2 | 6.34 / 6.36 / fail / 6.36 | identical | 94.7% | 94.7% |

The other 13 scenarios were not rerun.

### Points for the manuscript

1. **Rollback rates do not all reproduce.** Two of three differ from Table III at tau = 0.05. Other thresholds from 0.10 to 0.30 do not explain both. The cause is unknown; the original session 4 result file would settle it.
2. **Slots are not independent channel realisations.** The paper states that they are. The code resets the channel once per SNR point and then runs 200 consecutive 1 ms slots, without setting a channel seed, so each point covers about 0.2 s of one fading realisation, reused across SNR points. At 5 Hz Doppler, neighbouring slots are strongly correlated. This bears directly on the reviewers' request for independent runs and confidence intervals. The new campaign seeds the channel, as the handover specifies.
3. **Block sizes.** The baseline code gives TBS 9480 and 14976 coded bits. The paper states 10504 and 16224, which are the values for DMRS AddPos 0.
4. **The BLER crossings rest on coarse sampling.** In these three scenarios BLER falls from about 0.4 at 6 dB to 0 at 8 dB (R1), and the script substitutes 1e-4 for zero before interpolating. The second decimal is not meaningful.

Data: `results/lenovo/L0_repro/paper_points_*.csv` and `slot_d_baseline_dmrs_0.mat`.

## 9. Open issues

- The rollback difference in section 8 is still unexplained; the original `session4_results.mat` would help.

## 10. Full tables (computed from the raw timing files)

`raw_ms_single_blocked_n100.csv`, 100 timed repetitions

| Item | mean | median | std | p95 | min | max | vs R3-only (mean) | vs R3-only (median) |
|---|---|---|---|---|---|---|---|---|
| R1_CPU | 13.66 | 13.63 | 0.60 | 14.57 | 11.36 | 15.83 |  |  |
| R1_GPU | 17.52 | 17.33 | 0.99 | 18.87 | 16.40 | 25.14 |  |  |
| R3_GPU | 16.74 | 16.68 | 0.38 | 17.49 | 16.12 | 18.03 |  |  |
| R3_CPU | 348.53 | 344.37 | 36.62 | 354.57 | 335.90 | 707.50 |  |  |
| det_R5 | 0.05 | 0.04 | 0.01 | 0.09 | 0.03 | 0.09 |  |  |
| det_R5c | 0.85 | 0.84 | 0.05 | 0.86 | 0.83 | 1.31 |  |  |
| LDPC_CPU | 8.63 | 8.54 | 0.85 | 10.09 | 7.46 | 11.24 |  |  |
| LDPC_GPU | 14.50 | 14.18 | 1.30 | 18.87 | 13.80 | 20.36 |  |  |
| R3only | 26.85 | 26.21 | 1.76 | 29.99 | 24.55 | 31.98 |  |  |
| R5_serial | 43.59 | 43.67 | 2.20 | 47.00 | 39.50 | 48.89 | +62.3% | +66.6% |
| R5c_serial | 52.74 | 44.20 | 47.72 | 82.51 | 39.73 | 502.96 | +96.4% | +68.6% |
| R5_async | 41.92 | 41.90 | 3.00 | 46.72 | 35.63 | 51.24 | +56.1% | +59.8% |
| R5c_async | 42.41 | 42.10 | 9.63 | 45.78 | 36.00 | 133.70 | +57.9% | +60.6% |
| dec2_serial | 17.83 | 17.48 | 2.06 | 21.07 | 15.09 | 28.62 |  |  |
| CRC_serial | 58.98 | 57.38 | 7.02 | 67.19 | 53.28 | 109.84 | +119.7% | +118.9% |
| CRC_async_serialdec | 51.12 | 50.58 | 2.96 | 55.44 | 44.70 | 56.04 | +90.4% | +93.0% |

`raw_ms_pools_blocked_n100.csv`, 100 timed repetitions

| Item | mean | median | std | p95 | min | max | vs R3-only (mean) | vs R3-only (median) |
|---|---|---|---|---|---|---|---|---|
| R1_CPU | 12.99 | 13.01 | 0.77 | 14.28 | 11.73 | 15.43 |  |  |
| R3only | 25.63 | 25.13 | 1.67 | 29.72 | 24.20 | 33.66 |  |  |
| R5_serial | 42.52 | 42.01 | 2.69 | 46.19 | 38.26 | 56.85 | +65.9% | +67.2% |
| R5_proc2 | 80.82 | 79.46 | 9.88 | 94.09 | 68.96 | 97.16 | +215.3% | +216.3% |
| R5c_proc2 | 84.12 | 88.92 | 9.32 | 95.91 | 69.93 | 100.49 | +228.2% | +253.9% |
| R5_procR1 | 54.29 | 53.08 | 4.13 | 62.16 | 48.91 | 66.76 | +111.8% | +111.3% |
| R5c_procR1 | 52.15 | 51.07 | 2.71 | 58.32 | 49.08 | 63.35 | +103.4% | +103.3% |
| dec2_serial | 16.26 | 16.06 | 1.12 | 18.96 | 14.17 | 19.71 |  |  |
| dec2_proc | 43.47 | 42.86 | 2.42 | 48.97 | 38.71 | 50.73 |  |  |
| CRC_async_procdec | 73.57 | 72.04 | 3.23 | 80.47 | 70.05 | 83.92 | +187.0% | +186.7% |

`raw_ms_single_mixed_subset_n30.csv`, 30 timed repetitions

| Item | mean | median | std | p95 | min | max | vs R3-only (mean) | vs R3-only (median) |
|---|---|---|---|---|---|---|---|---|
| R1_CPU | 12.97 | 12.71 | 1.04 | 15.32 | 11.93 | 16.86 |  |  |
| R3_GPU | 21.21 | 20.74 | 1.31 | 23.67 | 19.61 | 24.57 |  |  |
| det_R5 | 0.12 | 0.11 | 0.02 | 0.17 | 0.10 | 0.18 |  |  |
| det_R5c | 0.84 | 0.83 | 0.05 | 0.93 | 0.77 | 0.97 |  |  |
| LDPC_CPU | 8.99 | 9.01 | 0.47 | 9.66 | 7.52 | 9.97 |  |  |
| R3only | 30.44 | 30.72 | 1.08 | 32.30 | 28.33 | 32.77 |  |  |
| R5_serial | 43.49 | 42.73 | 2.16 | 47.66 | 39.82 | 48.18 | +42.9% | +39.1% |
| R5c_serial | 43.91 | 43.50 | 1.43 | 46.78 | 41.93 | 47.05 | +44.3% | +41.6% |
| R5_async | 40.40 | 39.85 | 2.14 | 45.25 | 37.83 | 46.58 | +32.7% | +29.7% |
| R5c_async | 40.42 | 40.26 | 1.60 | 45.28 | 37.56 | 45.56 | +32.8% | +31.0% |
| dec2_serial | 17.49 | 17.72 | 0.87 | 18.57 | 14.84 | 18.66 |  |  |
| CRC_serial | 51.65 | 51.44 | 1.76 | 56.83 | 48.86 | 57.04 | +69.7% | +67.4% |
| CRC_async_serialdec | 49.67 | 49.06 | 2.61 | 53.92 | 45.51 | 56.27 | +63.2% | +59.7% |

`raw_ms_single_mixed_n100.csv`, 100 timed repetitions

| Item | mean | median | std | p95 | min | max | vs R3-only (mean) | vs R3-only (median) |
|---|---|---|---|---|---|---|---|---|
| R1_CPU | 13.47 | 13.49 | 3.68 | 14.48 | 9.86 | 47.66 |  |  |
| R1_GPU | 23.23 | 22.97 | 1.99 | 26.90 | 18.44 | 30.25 |  |  |
| R3_GPU | 80.08 | 46.70 | 99.30 | 386.33 | 17.01 | 394.77 |  |  |
| R3_CPU | 364.74 | 352.57 | 41.53 | 463.30 | 337.05 | 546.17 |  |  |
| det_R5 | 0.13 | 0.12 | 0.03 | 0.19 | 0.09 | 0.22 |  |  |
| det_R5c | 0.88 | 0.89 | 0.13 | 0.98 | 0.64 | 1.94 |  |  |
| LDPC_CPU | 8.40 | 8.27 | 1.16 | 9.62 | 7.19 | 17.79 |  |  |
| LDPC_GPU | 34.52 | 32.06 | 7.78 | 50.16 | 17.86 | 53.06 |  |  |
| R3only | 91.28 | 56.72 | 102.18 | 389.20 | 28.63 | 461.53 |  |  |
| R5_serial | 100.08 | 67.60 | 98.62 | 396.62 | 38.50 | 441.46 | +9.6% | +19.2% |
| R5c_serial | 95.75 | 69.23 | 89.37 | 396.69 | 40.77 | 450.89 | +4.9% | +22.1% |
| R5_async | 81.31 | 65.51 | 64.30 | 231.99 | 35.19 | 398.74 | -10.9% | +15.5% |
| R5c_async | 82.80 | 61.42 | 77.41 | 254.48 | 37.02 | 435.53 | -9.3% | +8.3% |
| dec2_serial | 16.32 | 16.05 | 1.38 | 19.51 | 14.23 | 20.53 |  |  |
| CRC_serial | 92.26 | 74.71 | 71.69 | 203.24 | 46.72 | 429.57 | +1.1% | +31.7% |
| CRC_async_serialdec | 96.04 | 69.86 | 79.87 | 376.00 | 42.92 | 399.04 | +5.2% | +23.2% |

`raw_ms_single_mixed_n30.csv`, 30 timed repetitions

| Item | mean | median | std | p95 | min | max | vs R3-only (mean) | vs R3-only (median) |
|---|---|---|---|---|---|---|---|---|
| R1_CPU | 14.26 | 13.82 | 6.59 | 16.79 | 10.14 | 47.90 |  |  |
| R1_GPU | 23.60 | 23.60 | 2.43 | 29.76 | 19.46 | 29.93 |  |  |
| R3_GPU | 81.62 | 46.59 | 105.02 | 386.81 | 19.77 | 408.07 |  |  |
| R3_CPU | 374.48 | 354.19 | 60.22 | 524.96 | 338.74 | 567.83 |  |  |
| det_R5 | 0.13 | 0.12 | 0.02 | 0.17 | 0.11 | 0.17 |  |  |
| det_R5c | 0.86 | 0.88 | 0.07 | 0.94 | 0.70 | 0.99 |  |  |
| LDPC_CPU | 8.42 | 8.09 | 1.83 | 9.91 | 7.13 | 17.49 |  |  |
| LDPC_GPU | 36.09 | 35.19 | 5.95 | 45.83 | 27.52 | 49.39 |  |  |
| R3only | 82.86 | 55.21 | 98.83 | 387.37 | 28.83 | 483.32 |  |  |
| R5_serial | 116.90 | 70.30 | 112.49 | 412.47 | 37.84 | 434.37 | +41.1% | +27.3% |
| R5c_serial | 106.79 | 70.33 | 110.13 | 405.48 | 39.29 | 468.74 | +28.9% | +27.4% |
| R5_async | 72.77 | 63.70 | 41.67 | 143.48 | 36.31 | 261.72 | -12.2% | +15.4% |
| R5c_async | 67.80 | 62.28 | 24.84 | 121.71 | 36.40 | 129.22 | -18.2% | +12.8% |
| dec2_serial | 16.16 | 15.99 | 1.06 | 18.60 | 14.65 | 19.39 |  |  |
| CRC_serial | 98.82 | 74.83 | 89.80 | 399.50 | 46.98 | 437.27 | +19.3% | +35.5% |
| CRC_async_serialdec | 100.71 | 74.04 | 93.11 | 417.85 | 45.16 | 428.93 | +21.5% | +34.1% |

