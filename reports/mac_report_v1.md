# Mac Studio forensic report v1 (TCCN-TP-26-0874, Paper 3)

Date of checks: 18 Dec 2026. Handover followed: `HANDOVER_MacStudio_v2.md` (copied into `~/paper3_mac_check/`, SHA-256 `d71506c9…1eb875`).
No original file was edited, moved, renamed or deleted. All analysis ran on read-only copies in `~/paper3_mac_check/originals/`. MATLAB scripts I wrote are in `~/paper3_mac_check/work/` (`t3_inspect.m`, `t6_blocksizes.m`), and their output is in `work/t3_out.txt` and `work/t6_out.txt`. No BLER campaign was run.

## Summary of findings

1. **The rollback column of Table IV is not reproduced by any file on this Mac. 13 of its 16 entries disagree with the original result file.** The original result file `paper3_session4/session4_results.mat` and its log both give mean rollback **26.8%** (baseline), **33.0%** (AddPos 0) and **94.7%** (AddPos 2) at τ = 0.05. These are the Lenovo rerun values. Only three Table IV rows (Doppler 500 Hz 60.5%, QPSK 2.0%, AddPos 2 94.7%) equal the file. The other 13 are 8.8 to 21.1 percentage points lower. No script, result file or command-history entry produces them (T3).
2. `hGetFeaturesAndLabels_R5v2.m` **exists** (`~/Documents/MATLAB/`), and so does the script that used it, `session4_full_benchmark.m`. R5v2 is functionally identical to R5 in everything that affects d, the rollback decision and the decoder (T3b).
3. **No receiver script used for the paper clears the decoder soft buffer.** The MathWorks example does (`resetSoftBuffer` on sequence timeout). R5, R5c, R5e, R5v2 and the session4 copy of R5 do not (T4).
4. **The paper's block sizes (TBS 10504, G 16224) are AddPos 0 values. They come from the latency scripts, which never apply the AddPos setting to the PUSCH object.** All R5 BLER runs at AddPos 1 used TBS 9480 / G 14976 (T6).
5. **An earlier session 4 script (`session4_Ro_R1_R3_R5_benchmark.m`) used the transmitted bits as a stand-in for R1.** It was stopped by the user and is not the source of Table IV. Its existence should be known (T3).
6. **The dates do not match the handover.** All original Paper 3 code, logs and results on this Mac are dated **18–23 May 2026**, not November 2026.
7. **T7: Table II does not reproduce with the Lenovo script on this Mac's CPU.** R3 is 79.45 ms against 72.10 ms, and R5 is 94.56 ms measured against an 85.06 ms sum. On a CPU, R5's overhead over the R3-only pipeline is +5.8% to +9.8% (mean), depending on protocol. Every mean is above 5%, though the R5c median in mixed order is +4.6%. On the Lenovo GPU the overhead is +32.7% to +62.3%. The 'async' items are serial on a CPU. No concurrent result exists from this Mac. The slot used was AddPos 1, receive array [1 2 1 1 1] and cell ID 1, not the Table II slot (T7).

---

## T1. Environment

Source: `system_profiler SPHardwareDataType`, `sw_vers`, MATLAB `ver` (output in `work/T1_ver.txt`), `/Applications/MATLAB_R2025b.app/VersionInfo.xml`.

| Item | Value |
|---|---|
| Model | Mac Studio, Model Identifier Mac15,14 |
| Chip | Apple M3 Ultra, 32 cores (24 performance + 8 efficiency) |
| RAM | 512 GB |
| macOS | 26.5.1 (build 25F80) |
| MATLAB | R2025b Update 3, version 25.2.0.3123386 (VersionInfo date 29 Dec 2025) |
| `maxNumCompThreads` | 32 |
| GPU for MATLAB | none (Apple silicon, no CUDA device). `canUseGPU` is false here, so R5v2 runs R3 on the CPU. |

Toolboxes reported by `ver` (all version 25.2, R2025b) include: 5G Toolbox, Communications Toolbox, Deep Learning Toolbox, Parallel Computing Toolbox, Signal Processing Toolbox, DSP System Toolbox, Statistics and Machine Learning Toolbox, LTE Toolbox, WLAN Toolbox, Wireless HDL Toolbox, Wireless Testbench, Phased Array System Toolbox, RF Toolbox, Satellite Communications Toolbox and Optimization Toolbox. The full list (about 100 products) is in `work/T1_ver.txt`.

Environment note: command-line MATLAB (`matlab -batch`) fails at startup on this Mac ("The path may be bad"; `ver` undefined). The likely cause is `~/Documents/MATLAB/pathdef.m` (dated 18 May 2026, written for an earlier release), because R2025b ships no `toolbox/local/pathdef.m`. I did not edit it. Every batch run here starts with `restoredefaultpath`, which affects only that session. An earlier MATLAB crash dump from 18 May 2026 (`~/matlab_crash_dump.50441-1`) exists. One more dump was created today by my first failed batch start (`~/matlab_crash_dump.2931-1`).

---

## T2. Inventory of the original files

**Method.** Spotlight (`mdfind`) found the scripts by name, and a `find` listed every `.m`/`.mlx` under the home folder. A content search for "rollback | DeepRx | R5 | hEvaluateLinkPerformance" ran until the user asked me to stop it. Both content-search processes were stopped; their partial list is in `work/kw_m.txt`. After that, searching was limited to `~/Documents/MATLAB/Paper 3/`, the example folder, `~/paper3_mac_check/` and the MATLAB command history.

**Copies.** 137 files were copied (not moved) with `cp -p` into `~/paper3_mac_check/originals/`. The path under the home folder is preserved, so `originals/Documents/MATLAB/X` is the copy of `~/Documents/MATLAB/X`. The copies are read-only. Every copy's SHA-256 was checked against its original, and all match.
- Full map with original path, size, modified date, SHA-256 and copy path: `~/paper3_mac_check/originals_inventory.tsv`
- `~/paper3_mac_check/originals/SHA256SUMS` (137 lines; `shasum -a 256 -c` passes)

**Lenovo comparison.** `~/paper3_mac_check/lenovo/SHA256SUMS` does not exist, so no comparison was made. If it is added, compare by hash against `originals/SHA256SUMS`.

**What was found and copied.**
- `~/Documents/MATLAB/Paper 3/` (33 files): `hGetFeaturesAndLabels_R5.m`, `_R5c.m`, `_R5e.m`, `session1…session7` scripts, `session4_log.txt` (the aborted 12:19 run), `generate_paper_figures.m` / `_v2.m`, `diagnose_R1_path.m`, `diagnostic_p_cw_sweep.m`, `step1…step7` scripts, `default_config.m`, `STClipLayer.m`, `DataREExtractLayer.m`, `Figures.docx`.
- `~/Documents/MATLAB/` (loose): **`hGetFeaturesAndLabels_R5v2.m`**, **`session4_full_benchmark.m`**, `session5b_latency_benchmark.m`, `smoke_test_V2.m`, `smoke_test_v2_AddPos2.m`, `STClipLayer.m`, `session1_log.txt`, `step5_r1_bler_4rx_fast.csv`.
- `~/Documents/MATLAB/paper3_session1, 1b, 2, 3, 3b, 3d, 4, 5, 6, 7, diagnostics, figures/`: all result `.mat` files including **`paper3_session4/session4_results.mat`**, `session5a_targeted_results.mat`, `session5b_latency.mat`, `session5c_R5c_latency.mat`, `session6_results.mat`, `session7_results.mat`, `session1b_results.mat`, `R5_init.mat` (and `.zip`), `R5_trained.mat`, the figure `.fig`/`.png` files, and **a third copy of `hGetFeaturesAndLabels_R5.m` in `paper3_session4/`** (it differs; see T3b). `paper3_session3c/` is empty.
- MathWorks example folder `~/Documents/MATLAB/Examples/R2025b/pre6g/AINativeFullyConvolutionalReceiverExample/` (release R2025b, unpacked 20 May 2026): `AINativeFullyConvolutionalReceiverExample.mlx`, `DeepRx_2M.mat`, `HARQEntity.m`, `hCreateDeepRx.m`, `hEvaluateLinkPerformance.m`, `hGetAdditionalSystemParameters.m`, `hGetFeaturesAndLabels.m`, `hTrainDeepRx.m`, plus Paper 3 files saved there: `session1…session7` logs (including **the complete session 4 log**), `session3c_evaluate_R5_per_SNR.m`, `session4_Ro_R1_R3_R5_benchmark.m` (identical hash to the `Paper 3/` copy) and `smoke_test_session4b.m`.
- MATLAB command history and editor state: `~/Library/Application Support/MathWorks/MATLAB/R2025b/History.xml`, `MATLAB_Editor_State.xml`.
- `~/Downloads/summary_rollback.csv`. **Not an original.** It is dated 18 Dec 2026 17:43 and uses scenario labels C1–C6 that appear in no May script. It is probably a Lenovo campaign output placed here today. It was copied and flagged, not analysed.

**Key files (SHA-256):**

| File | Size (B) | Modified | SHA-256 |
|---|---|---|---|
| `~/Documents/MATLAB/Paper 3/hGetFeaturesAndLabels_R5.m` | 9922 | 2026-05-22 13:53 | `96d5139915a4e9a211d4e233331b3572d5530f180eb9669fd10efa7b88bf4757` |
| `~/Documents/MATLAB/paper3_session4/hGetFeaturesAndLabels_R5.m` | 10051 | 2026-05-22 13:45 | `df81dda551c2a83f0586f9a537ac3bc3581bea7374b08aed74a7f18df285d9b8` |
| `~/Documents/MATLAB/hGetFeaturesAndLabels_R5v2.m` | 11250 | 2026-05-22 16:40 | `2334feedb85e546e9869338d9759cc59fa2b8c25760d5135d85006186839c81e` |
| `~/Documents/MATLAB/Paper 3/hGetFeaturesAndLabels_R5c.m` | 11424 | 2026-05-22 20:46 | `a2943ba4c9169a013f16f50fb738ce1dd50650f2f19eed0a4d8e4e41ad921d10` |
| `~/Documents/MATLAB/Paper 3/hGetFeaturesAndLabels_R5e.m` | 11243 | 2026-05-22 23:48 | `370cda79aab2f655dd12bc6cee220fc51db4a40ead05c274ebc0e222c3127eb4` |
| `~/Documents/MATLAB/session4_full_benchmark.m` | 7449 | 2026-05-22 16:40 | `e1c4c7c5de1a7cd7cb4585acb852ce2facf9f0375fd003e7498d4e73589ee356` |
| `~/Documents/MATLAB/paper3_session4/session4_results.mat` | 255112 | 2026-05-22 18:09 | `18a51d2de0ca6f1d22f6eb593d94be5567619591d515bd24a836ef86b62dd3ca` |
| `…/AINativeFullyConvolutionalReceiverExample/session4_log.txt` | 18077 | 2026-05-22 18:09 | `47d8a2b96be50583a496288e4c7b108dea69935f42ca58997766a98fe3bdb7df` |
| `~/Documents/MATLAB/Paper 3/session4_Ro_R1_R3_R5_benchmark.m` | 15383 | 2026-05-22 12:19 | `d2a40e64e598b763824b3c35207e3ee22ded4da9a793afc14ab0d5cc1bb62572` |
| `~/Documents/MATLAB/Paper 3/session4_log.txt` | 13399 | 2026-05-22 12:28 | `d9ba884e9193ba61f14b865cbeddd86f52762dbbed06923f074074d44faf83db` |
| `~/Documents/MATLAB/session5b_latency_benchmark.m` | 11652 | 2026-05-22 17:46 | `fc884a487e472c8bf84640e5215715a89efbd7fb36092a43c1fbf45945c36b58` |
| `~/Documents/MATLAB/paper3_session5/session5b_latency.mat` | 16896 | 2026-05-22 18:13 | `5efcc28a6d823d8c8361a5f717c1fd6f8b6ad2d59a40300731638ada5ada0bb2` |
| `~/Documents/MATLAB/paper3_session5/session5a_targeted_results.mat` | 98544 | 2026-05-22 22:07 | `535732da45e5451fd57f84bb51ca4f6285a54e8007eb62788f4ff0dff3a741f2` |
| `~/Documents/MATLAB/paper3_session2/R5_init.mat` | 6944661 | 2026-05-21 18:22 | `d060d85e640ea284c19e4850f087c1f999f16cf8b21ec48337ad6298420f8593` |
| `…/AINativeFullyConvolutionalReceiverExample/DeepRx_2M.mat` | 4684665 | 2026-05-20 17:58 | `ce7d0871bce79a8fa3da6fbb84f85bb745f7f2ac2f4b39dee8a7e177db15fef1` |
| `…/AINativeFullyConvolutionalReceiverExample/HARQEntity.m` | 22753 | 2026-05-20 17:58 | `441fdf1ddc767692b6a000b601f320ca5558901e400640611e700f48dfcf2504` |
| `…/AINativeFullyConvolutionalReceiverExample/hGetFeaturesAndLabels.m` | 22451 | 2026-05-20 17:58 | `66cb1f8707a7564f8887bf37b370b9c6af48c0c4c5c80f2617714bd5f678565e` |

Note for the Lenovo: its report says `HARQEntity.m` "came from the R2026a example". The R2025b `HARQEntity.m` used in May is the one above; compare the hashes.

**Searched for and missing:**
- No `session*.mlx` and no other `session*_results.mat` beyond those listed.
- **The original working folder `iCloud Drive/6G/Paper 3/matlab/` no longer exists.** The MATLAB editor state lists most Paper 3 scripts at that path, and the aborted session 4 run's stack trace shows it ran from there. Its contents appear to have moved to `~/Documents/MATLAB/Paper 3/`, but that cannot be confirmed file by file.
- A Time Machine local snapshot `com.apple.TimeMachine.2026-05-20-175038.local` exists. It predates sessions 4–7 (22–23 May) and was not mounted.
- Found but not copied (Lenovo-origin, December): `iCloud/6G/lenovo_report.md` (skimmed for context before the user's scope restriction) and `iCloud/6G/campaign_run.m` (listed by the search, not opened).

---

## T3. Rollback discrepancy

### T3a. The result file

`paper3_session4/session4_results.mat` (copy) holds `allResults` (1×1 struct with one field per scenario), `scen` (1×16), `sp0`, `detThresh` (= 0.05) and `snrList` (= −2:2:18). These variable names show it was written by `session4_full_benchmark.m` line 119, not by `session4_Ro_R1_R3_R5_benchmark.m` (which saves `baseParams`, `detCfg`). Each scenario has `BLER_R0/R1/R3/R5`, `CodedBER_R0/R1/R3/R5` and `Rollback` (1×11).

Per-SNR rollback (%) read from the file (`work/t3_out.txt`). It is identical to the example-folder `session4_log.txt` (run started 22 May 2026 16:41, finished after 88.4 min):

| Scenario | −2 | 0 | 2 | 4 | 6 | 8 | 10 | 12 | 14 | 16 | 18 | **mean** |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | 100 | 100 | 75.0 | 19.5 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | **26.8** |
| dmrs_0 (AddPos 0) | 100 | 100 | 99.0 | 57.5 | 6.5 | 0 | 0 | 0 | 0 | 0 | 0 | **33.0** |
| dmrs_2 (AddPos 2) | 100 | 100 | 100 | 100 | 100 | 100 | 98.0 | 89.5 | 87.0 | 84.0 | 83.5 | **94.7** |

**How the file's figure is computed (confirmed from code):**
- **Slots:** 200 consecutive slots per SNR point (`NFrames = 20`), one `RandStream('Threefry','Seed',k*1000+s)` per scenario k and SNR index s (`session4_full_benchmark.m` line 88; R5v2 lines 40–41). The channel is reset once per SNR point (R5v2 line 74), not per slot.
- **d:** per slot, `mean(bits_R1 ~= bits_R3)` over all G coded bits. `bits = LLR < 0`, where LLR_R1 is the descrambled, CSI-weighted MMSE output of `nrPUSCHDecode` and LLR_R3 is the descrambled DeepRx output (R5v2 lines 184–186).
- **Rollback decision:** `d > τ`, with τ = 0.05 (strict inequality, R5v2 line 187).
- **Per SNR:** `RollbackRate = nRollback / NSlots` (R5v2 line 226).
- **Per scenario:** `mean(r.Rollback,'omitnan')*100` over **all 11 SNR points from −2 to 18 dB** (`session4_full_benchmark.m` line 135).

**Comparison with Table IV of the manuscript** ("Paper3 v27 final.docx", 24 May 2026, read only). The Table IV caption says "mean rollback rate per scenario" at τ = 0.05.

| Scenario | Table IV | File / log | File − paper |
|---|---|---|---|
| Baseline | 5.7 | 26.8 | 21.1 |
| CDL-B | 16.6 | 31.9 | 15.3 |
| CDL-D | 14.7 | 23.5 | 8.8 |
| TDL-B | 23.1 | 37.8 | 14.7 |
| TDL-C | 23.9 | 38.5 | 14.6 |
| TDL-D | 19.7 | 34.7 | 15.0 |
| TDL-E | 16.6 | 34.4 | 17.8 |
| Doppler 50 | 10.4 | 26.0 | 15.6 |
| Doppler 200 | 13.5 | 28.5 | 15.0 |
| Doppler 500 | 60.5 | 60.5 | 0.0 |
| QPSK | 2.0 | 2.0 | 0.0 |
| AddPos 0 | 18.0 | 33.0 | 15.0 |
| AddPos 2 | 94.7 | 94.7 | 0.0 |
| DS 30 ns | 19.6 | 34.3 | 14.7 |
| DS 100 ns | 18.7 | 33.0 | 14.3 |
| DS 1000 ns | 10.4 | 26.2 | 15.8 |

The operating-SNR columns of Table IV do match this file. For example, baseline 6.3/6.4/6.4/6.4 (file 6.33/6.35/6.36/6.36), DS 30 ns 12.3/14.2/12.3/12.3 (file 12.27/14.23/12.28/12.28), and Doppler 500 R1/R5 "fail" (file NaN). The manuscript text also quotes per-SNR values that match the file: for AddPos 2, "84 to 100 percent" from 8 to 18 dB; for Doppler 500, 32% at 12 dB and 18% at 18 dB.

**Candidate definitions tested** against all 16 rows of the file (`work/t3_inspect.m`): mean over SNR ≥ 0, ≥ 2 and ≥ 4 dB; median; mean excluding 100% points; mean over points where R5, R3 or R1 BLER < 1; mean over points where R5 BLER > 0; and a BLER-weighted mean. **None reproduces the 13 differing rows.** The closest is the mean over SNR ≥ 2 dB (9 points): within 0.9 points for 10 of those 13 rows, but off by 4.8 (baseline 10.5 vs 5.7), 8.1 (CDL-D 6.6 vs 14.7) and 3.2 (TDL-E 19.8 vs 16.6). The baseline's per-SNR values (100, 100, 75, 19.5, 0…) cannot give 5.7 by any subset mean over 9, 10 or 11 points.

**Other runs that also do not give 5.7 / 18.0:**
- `session5a_targeted_results.mat` (τ sweep, 3 scenarios, re-seeded): baseline mean rollback is 58.3 / 26.5 / 4.7 / 0.0 / 0.0% at τ = 0.01 / 0.05 / 0.10 / 0.20 / 0.50; AddPos 2 is 100 / 94.6 / 66.9 / 1.0 / 0.0%. It has no AddPos 0.
- The aborted `session5a_tau_sweep` run (`session5a_log.txt`) printed baseline 58.3 / 26.5 / 4.7% before the user stopped it.
- The aborted 12:19 session 4 run (`Paper 3/session4_log.txt`, ground-truth proxy, see below) printed baseline per-SNR rollback 100, 100, 93.5, 79.5, 59.5, 32.5, 16.0, 6.0, 1.0, 0.5, 0.0%, a mean of 44.4%.

### T3b. R5v2 vs R5

`diff "Paper 3/hGetFeaturesAndLabels_R5.m" hGetFeaturesAndLabels_R5v2.m`. Every difference:
- `makeDec` becomes a nested function instead of a local function: same properties (MultipleHARQProcesses, TargetCodeRate, LDPCDecodingAlgorithm, MaximumLDPCIterationCount). **No effect.**
- R0 and R1 CSI weighting is inlined ("VERBATIM MathWorks lines …"). Qm is computed as `length(LLR)/length(rxSymbols)` instead of `G/Gd/NumLayers`; these are equal for one layer without transform precoding. **No effect on d.**
- R3: `if canUseGPU, predict(..., gpuArray(...))`. On this Mac `canUseGPU` is false, so R3 runs on the CPU as in R5. **No effect on values** beyond floating-point differences between devices.
- Variable renames (`LLR_R1` to `ulschLLRs_R1` and so on); `maxThroughput` removed. **No effect.**
- **Unchanged:** d definition, τ test (`>`), the use of R1's CRC to drive HARQ (`updateAndAdvance(harqEntity, blk1, …)`), `rvSeq = 0`, `EnableHARQ = false`, one HARQ process, seeding, a single `reset(channel)`, and **no `resetSoftBuffer`**.

Conclusion (confirmed): R5v2 and R5 should give the same results on CPU. This is consistent with the Lenovo reproducing the file's operating SNRs and its 26.8 / 33.0 / 94.7% rollback with R5.

**Third variant (important).** `paper3_session4/hGetFeaturesAndLabels_R5.m` (13:45, before R5v2) differs from `Paper 3/hGetFeaturesAndLabels_R5.m` only by two added lines:
```
129: LLR_R0 = nrPUSCHDescramble(LLR_R0, simLocal.PUSCH.NID, simLocal.PUSCH.RNTI, []);
139: LLR_R1 = nrPUSCHDescramble(LLR_R1, simLocal.PUSCH.NID, simLocal.PUSCH.RNTI, []);
```
`nrPUSCHDecode` already descrambles (toolbox `nrPUSCHDecode.m` header, line 13, and line 479), so this copy descrambles R0 and R1 twice. It was the version on the path for `smoke_test_session4b.m` and `diagnose_R1_path.m`. `session4_full_benchmark.m` adds the same folder to the path but calls `hGetFeaturesAndLabels_R5v2` explicitly (line 87), so this copy did not feed Table IV.

### T3c. Script that produced the rollback column

`~/Documents/MATLAB/session4_full_benchmark.m` (22 May 2026 16:40):
```
15:  detThresh = 0.05;
38:  snrList = -2:2:18;
87:  r = hGetFeaturesAndLabels_R5v2(sp_local, rp, ...
88:      Net=netR3, DisagreementThreshold=detThresh, Iteration=k*1000+s);
93:  Rollback(s)= r.RollbackRate;
135: rb = mean(r.Rollback,'omitnan')*100;
143: fprintf('%-32s %s %s %s %s %s  %5.1f%%\n', r.desc, fs0, fs1, fs3, fs5, d, rb);
```
`~/Documents/MATLAB/hGetFeaturesAndLabels_R5v2.m`:
```
184: bits_R1 = double(ulschLLRs_R1 < 0);
185: bits_R3 = double(ulschLLRs_R3 < 0);
186: disagreement = mean(bits_R1 ~= bits_R3);
187: if disagreement > opts.DisagreementThreshold
188:     ulschLLRs_R5 = ulschLLRs_R1;
189:     nRollback = nRollback + 1;
226: results.RollbackRate = nRollback / NSlots;
```
This script printed the table at the end of the example-folder `session4_log.txt`, with "mean RB%" = 26.8 (baseline), 33.0 (AddPos 0) and 94.7 (AddPos 2).

**Earlier, different session 4 script.** `session4_Ro_R1_R3_R5_benchmark.m` (identical in `Paper 3/` and the example folder) does **not** use the R5 helper. In `evaluate_R5_detector`, lines 280–293, the transmitted coded bits are used as the R1 decision ("we approximate R1 bits as the GROUND TRUTH for the disagreement metric"; line 293: `bits_R1_approx = T_slot(:);`). On rollback, R5 therefore outputs the true bits. R5 "BLER" there is uncoded, with no LDPC decoding (line 309: `blockErr_R5 = any(bits_R5 ~= T_slot(:));`). Its 22 May 12:19 run (`Paper 3/session4_log.txt`) was stopped by the user during scenario 2. It is not the source of Table IV, but it shows a prototype evaluation that would have been invalid.

### T3d. Most likely explanation

- **Confirmed:** The only 16-scenario rollback results on this Mac are in `session4_results.mat` and its log. They give 26.8 / 33.0 / 94.7% (mean over 11 SNR points, τ = 0.05) and match the Lenovo rerun exactly. For 13 of 16 rows, the Table IV rollback column was **not** computed from this file. No script, result file or MATLAB command-history entry on this Mac produces those 13 values. The three rows that match (Doppler 500, QPSK, AddPos 2) are the ones the manuscript discusses with per-SNR numbers in the text.
- **Hypothesis:** the 13 differing entries were entered or edited outside MATLAB while the manuscript was being written (between 23 and 24 May 2026), not computed. Ten of them sit 14.3–15.8 points below the file. They are close to, but not equal to, a mean over SNR ≥ 2 dB. Nothing on this Mac confirms where they came from. The handover says Table III; the manuscript v27 calls this table Table IV.

---

## T4. Soft-buffer and HARQ evidence in the originals

Line numbers refer to each file.

| Script | `resetSoftBuffer` | HARQ settings | New TB every slot? |
|---|---|---|---|
| MathWorks `hGetFeaturesAndLabels.m` (example) | **Yes.** Line 223, `resetSoftBuffer(decodeULSCHLocal, harqEntity.HARQProcessID);` inside `if harqEntity.NewData … if harqEntity.SequenceTimeout` | 42–48: `EnableHARQ = false; NHARQProcesses = 1`; 141–146: `rvSeq = [0 2 3 1]` if HARQ is enabled, else `rvSeq = 0`; 198: `HARQEntity(harqSequence, rvSeq)`; 432: `updateAndAdvance(harqEntity, blkerr, …)` | Yes |
| `Paper 3/hGetFeaturesAndLabels_R5.m` | **Absent** | 14–15: `EnableHARQ = false; NHARQProcesses = 1`; 48: `rvSeq = 0`; 51/193: `MultipleHARQProcesses = true` (encoder and the 4 decoders); 68: `HARQEntity(0, rvSeq)`; 81–83: new `trBlk` if `NewData`; 169: `updateAndAdvance(harqEntity, blk1, …)` (R1's CRC only) | Yes |
| `paper3_session4/hGetFeaturesAndLabels_R5.m` | **Absent** | same as R5 (lines 14–15, 48, 68, 81, 171) | Yes |
| `hGetFeaturesAndLabels_R5v2.m` | **Absent** | 14–15, 48, 56, 77, 90–92, 208 (`blk1`) | Yes |
| `Paper 3/hGetFeaturesAndLabels_R5c.m` | **Absent** | 19–20, 53, 56/61, 82, 96–98, 220 (`blk1`) | Yes |
| `Paper 3/hGetFeaturesAndLabels_R5e.m` | **Absent** | 19–20, 53, 56/61, 82, 96–98, 216 (`blk1`) | Yes |

**Why every slot carries a new transport block (confirmed from code).** `HARQEntity.m` (example copy) lines 233–237 increment the RV index on error and reset it to 0 when it reaches `length(HarqRVSequence)`. With `rvSeq = 0` (length 1), every failure times out at once. So `NewData` (line 342: `TransmissionNumber == 0`) is true in every slot, a new random `trBlk` is generated each slot, and `SequenceTimeout` is true after any failed slot.

**What the decoder does without a reset (confirmed from the toolbox).** In `toolbox/5g/5g/+nr5g/+internal/TransportChannelDecoder.m`, `AutoFlushSoftBuffer` defaults to true (line 56) and flushes the buffer **only on a CRC pass**. On a CRC failure the combined LLRs are written back to the buffer (the block around line 634: "If TB errors … write into soft buffer"). Because the R5 scripts never call `resetSoftBuffer`, the next slot's new transport block is soft-combined with the failed block's LLRs. This applies to each of decR0, decR1, decR3 and decR5 separately, according to that decoder's own CRC result. decR5's buffer can mix R1 and R3 LLRs from different slots.

**Answer:** No version clears the decoder buffer, including R5v2. Only the unmodified MathWorks example does.

---

## T5. Training envelope from the code

Source: the example live script `AINativeFullyConvolutionalReceiverExample.mlx` (copy; text extracted to `work/example_mlx.txt`), `hTrainDeepRx.m`, `hGetAdditionalSystemParameters.m` and `hGetFeaturesAndLabels.m`, release R2025b.

**Randomised during training** (`hTrainDeepRx.m`, `hGetRandomizedParameters`, lines 329–340: uniform `rand` for continuous values, `randi` for integers):
```
simParameters.SNRInLimits = [-4 32];                % uniform, dB
simParameters.DelaySpreadLimits = [10e-9 300e-9];   % uniform, 10–300 ns
simParameters.MaximumDopplerShiftLimits = [0 500];  % uniform, 0–500 Hz
simParameters.DMRSAdditionalPositionLimits = [0 1]; % randi: 0 or 1
simParameters.DMRSConfigurationTypeLimits = [1 2];  % randi: 1 or 2
simParameters.ChannelTrain = ["CDL-B","CDL-C","CDL-D","TDL-B","TDL-C","TDL-D"];
simParameters.ChannelValidate = ["CDL-A","CDL-E","TDL-A","TDL-E"];
```
**Fixed during training** (mlx: "Note that the values of these parameters are fixed during training"):
```
simParameters.CarrierFrequency = 3.5e9;
simParameters.NSizeGrid = 26;           % 26 PRB at 15 kHz SCS
simParameters.SubcarrierSpacing = 15;
simParameters.ModulationType = '16QAM';
simParameters.CodeRate = 658/1024;
```
From `hGetAdditionalSystemParameters.m`: `TxAntennaSize = [1 1 1 1 1]` and `RxAntennaSize = [1 1 2 1 1]` (lines 75–76, i.e. 1 Tx and 2 Rx; the user's `NumTxAnts`/`NumRxAnts` are ignored); `NumLayers = 1`; `MappingType 'A'`; full-slot allocation; `TransformPrecoding = false`; `DMRSLength = 1`; `NumCDMGroupsWithoutData = 2`; `XOverhead = 0`. The network output size is `NBits = G/Gd` of the configured modulation (line 85–87), which is 4 for 16-QAM. The logs confirm "Output (L) size: [312 14 4]".

**Against the Lenovo's reading:**
- AddPos 0 to 1: **confirmed.**
- Delay spread 10 to 300 ns: **confirmed** (uniform).
- Doppler 0 to 500 Hz: **confirmed** (uniform).
- CDL-B/C/D and TDL-B/C/D: **confirmed** as training profiles. CDL-A, CDL-E, TDL-A and **TDL-E** are validation-only, so the paper's TDL-E scenario uses a profile not used for training.
- Additional points from the code: SNR is uniform from −4 to 32 dB. DMRS configuration type 1 and 2 are both used. **Modulation is fixed at 16-QAM**: QPSK is not in the training set (at inference it uses the first 2 of the 4 output channels, `L(:,:,1:Qm)`), and **64-QAM cannot be produced by this network** (4 output bit channels). PRB = 26 and SIMO 1×2 are fixed.
- Caveat: these are the code's settings for retraining (`TrainNow = true`). The paper used the shipped pretrained `DeepRx_2M.mat`, which contains `net` (dlnetwork) and `netParam` (struct, not inspected further). Nothing on this Mac shows the shipped model was trained with exactly these settings beyond the example's own text.

---

## T6. Block sizes

Computed with `nrPUSCHIndices` and `nrTBS` (`work/t6_blocksizes.m`, output in `work/t6_out.txt`). The configuration is `sp0` from `session4_full_benchmark.m` passed through the example's `hGetAdditionalSystemParameters` (copy), with DMRS configuration type 1, length 1, 2 CDM groups without data, 26 PRB, 1 layer, `TargetCodeRate` 658/1024 and `XOverhead` 0.

| Modulation | AddPos | NREPerPRB | Gd (data REs) | Qm | **G (coded bits)** | **TBS** |
|---|---|---|---|---|---|---|
| 16-QAM | 0 | 156 | 4056 | 4 | 16224 | 10504 |
| 16-QAM | 1 | 144 | 3744 | 4 | **14976** | **9480** |
| 16-QAM | 2 | 132 | 3432 | 4 | 13728 | 8712 |
| QPSK | 1 | 144 | 3744 | 2 | 7488 | 4736 |

**Why the paper has 10504 / 16224 (confirmed).** `hGetAdditionalSystemParameters` never sets `PUSCH.DMRS.DMRSAdditionalPosition`, so the PUSCH object keeps the `nrPUSCHConfig` default of **0**, verified in MATLAB. The R5 helpers apply AddPos explicitly (`simParameters.PUSCH.DMRS.DMRSAdditionalPosition = randParameters.DMRSAddPos;`, line 16). The latency scripts do not:
- `session5b_latency_benchmark.m` sets `simParameters.DMRSAdditionalPosition = 1` (line 44) but builds `pusch = simParameters.PUSCH` (line 58) without applying it. Its log reports "4056 PUSCH REs, Qm=4, trBlk=10504 bits".
- `session5c_latency_R5c.m` does the same (line 26). Its log reports "Bit vector length: 16224".

So the Table II latency measurements were made at **AddPos 0** (G = 16224, TBS = 10504). The BLER/rollback benchmark at baseline AddPos 1 used G = 14976 and TBS = 9480. This agrees with the Lenovo's finding 5.

Related latency facts read from files (relevant to Lenovo finding 6):
- `session5b_log.txt` prints component means R0 2.8400, R1 3.6855, R3 72.1046, R5 detector 0.1512 and LDPC 9.1226 ms (100 reps after 10 warmups, SNR 8 dB, one slot reused).
- It prints "R5 (detect+rollback) 85.0638 ms (= R1 + R3 + det)" plus LDPC, i.e. a serial sum of separately timed components.
- `generate_paper_figures_v2.m` lines 178–197 build Fig. 7 totals the same way, by stacking component means.

---

## T7. CPU latency with the new protocol

**Run on 18 Dec 2026, CPU only, on this Mac** (Apple M3 Ultra, 32 cores, 512 GB, MATLAB R2025b Update 3, 32 computational threads). Both protocols from the handover were run: separate loops and mixed order, each with 10 warmup and 100 timed repetitions.

**Slot used: the Lenovo L1 slot, DMRS additional position 1, receive array [1 2 1 1 1], cell ID 1** (CDL-C, 300 ns, 5 Hz, 16-QAM, 26 PRB, 8 dB, seed 42, G = 14976). This is not the slot behind Table II (see T7b).

**The items named `R5_async`, `R5c_async` and `CRC_async_serialdec` are serial on a CPU.** They appear in every table below as "serial on CPU" and are not concurrent measurements.

### T7a. Files and changes

- Received as `~/Downloads/lenovo_latency.zip` (SHA-256 `3eb5feef…2e2925`) with `README_T7.md`. Both were copied to `~/paper3_mac_check/lenovo_latency/`, and the zip was extracted to `lenovo_latency/received/` (read-only). **All 8 files match the hashes in the README.** `R5_init.mat` is byte-identical to this Mac's `paper3_session2/R5_init.mat`, and `STClipLayer.m` to `Paper 3/STClipLayer.m`.
- The Lenovo script has no CPU switch. I applied exactly the README's section 4 edits, untested on the Lenovo, to renamed copies in `~/paper3_mac_check/T7/code/lenovo/`. The originals are unchanged.
  - `L1_latency_mac.m`, SHA-256 `c56abdf9…b14d3`. Changes: function name, network path next to the script, `gpu = []`, no `gpuArray` inputs, `wait(gpu)` removed, `gpu`/`driver` set to `none`, and the worker network on the CPU. It also calls `L1_slot_mac`.
  - `L1_slot_mac.m`, SHA-256 `e6bdb084…23615`. Changes: function name, and `Xfeat_gpu` is a plain `dlarray` instead of a `gpuArray`.
  - No other line differs (`diff` checked).
- Skipped items in both runs: `R1_GPU`, `LDPC_GPU` and `R3_CPU`. `R3_CPU` would duplicate `R3_GPU`, which now runs on the CPU.
- **Labels:** the item `R3_GPU` in the output files ran on the **CPU** here. It is listed below as "R3 (CPU)". `R5_async`, `R5c_async` and `CRC_async_serialdec` are **not concurrent on a CPU**: `predict` returns only when R3 has finished (median 76.6 ms before R1 starts), so they are serial pipelines in a different order. **They must not be reported as concurrent.**
- **Check:** the build printed `disagreement d = 0.0081, LLR length 14976`, and every pipeline returned CRC err=0 with the transmitted bits. This is the README's criterion for a correct build. R5 selects R3 on this slot.

### T7b. Slot

The slot is the Lenovo L1 slot, not the May Table II slot:

| | Lenovo L1 slot (used here) | May `session5b` slot (Table II) |
|---|---|---|
| Rx array / NCellID | [1 2 1 1 1] / 1 | [1 1 2 1 1] / 0 (via the R2025b helper) |
| DMRS additional position | 1 | 0 (setting never applied, T6) |
| G (LLR length) | 14976 | 16224 |

Both use CDL-C, 300 ns, 5 Hz, 16-QAM, 26 PRB, 8 dB and seed 42. The R3 item in both scripts times predict + resource extraction + descrambling (`session5b_latency_benchmark.m` lines 189–194; `L1_latency.m` `r3fin`).

### T7c. Conditions

Other programs were **not** closed; I cannot close the author's applications. Both runs went one after another, never together: separate loops 122 s wall time (18:37–18:39), mixed order 110 s.

- **Open applications listed after the runs** (`lsappinfo`, foreground applications): Anaconda-Navigator, Claude, Finder, Google Chrome, Microsoft Word, Preview, TeamViewer, Terminal, TextEdit.
- **Processes using the CPU just before the first run** (`ps`, 18:37): WindowServer 35%, Microsoft AutoUpdate helper 32%, Claude app renderer 24%, Claude Code 14%, two Google Chrome helpers 11% and 9%. The 1-minute load average was 9.15, but that included the smoke-test MATLAB run that had just ended.
- I did not take the application list at the exact moment of the runs. Chrome, Claude and Microsoft AutoUpdate are confirmed as running then. The other applications in the list were probably open too, but this is not proven.

As on the Lenovo, this was a quiet machine, not one with every program closed.

### T7d. Results, separate loops (`raw_ms_single_blocked_subset_n100.csv`, n = 100)

| Item | mean | median | std | p95 | min | max | vs R3-only (mean) | vs R3-only (median) |
|---|---|---|---|---|---|---|---|---|
| R1 | 4.07 | 4.07 | 0.34 | 4.73 | 3.23 | 5.01 | | |
| R3 (CPU) | 79.45 | 78.88 | 2.74 | 84.32 | 74.82 | 88.07 | | |
| det_R5 | 0.05 | 0.05 | 0.02 | 0.06 | 0.03 | 0.20 | | |
| det_R5c | 0.43 | 0.34 | 0.25 | 0.90 | 0.21 | 1.58 | | |
| LDPC decode | 9.52 | 9.57 | 0.79 | 10.78 | 8.03 | 11.28 | | |
| R3-only pipeline | 86.11 | 85.38 | 3.76 | 92.43 | 79.76 | 102.19 | | |
| R5 serial | 94.56 | 92.60 | 6.50 | 104.24 | 84.41 | 119.49 | +9.8% | +8.5% |
| R5c serial | 97.14 | 97.76 | 4.45 | 103.52 | 87.37 | 116.20 | +12.8% | +14.5% |
| R5 "async" (serial on CPU) | 92.47 | 92.07 | 4.07 | 99.54 | 85.42 | 104.50 | +7.4% | +7.8% |
| R5c "async" (serial on CPU) | 95.17 | 94.92 | 2.02 | 98.88 | 91.06 | 100.01 | +10.5% | +11.2% |
| Decode both streams, serial | 17.97 | 17.83 | 1.21 | 20.17 | 14.20 | 20.74 | | |
| CRC-assisted, serial | 109.11 | 104.74 | 13.06 | 135.80 | 93.39 | 159.17 | +26.7% | +22.7% |
| CRC-assisted "async" (serial on CPU: R3, then R1, then both decodes) | 100.23 | 99.82 | 3.40 | 107.58 | 93.41 | 109.41 | +16.4% | +16.9% |

### T7e. Results, mixed order (`raw_ms_single_mixed_subset_n100.csv`, n = 100)

| Item | mean | median | std | p95 | min | max | vs R3-only (mean) | vs R3-only (median) |
|---|---|---|---|---|---|---|---|---|
| R1 | 4.59 | 4.49 | 0.60 | 5.26 | 3.80 | 8.20 | | |
| R3 (CPU) | 87.21 | 79.56 | 50.76 | 102.37 | 73.32 | 579.42 | | |
| det_R5 | 0.06 | 0.05 | 0.05 | 0.12 | 0.03 | 0.44 | | |
| det_R5c | 0.42 | 0.39 | 0.18 | 0.59 | 0.32 | 2.06 | | |
| LDPC decode | 8.29 | 8.13 | 1.67 | 9.85 | 5.77 | 19.20 | | |
| R3-only pipeline | 89.90 | 87.90 | 8.89 | 107.32 | 75.97 | 135.73 | | |
| R5 serial | 95.11 | 93.52 | 8.09 | 117.19 | 84.90 | 131.05 | +5.8% | +6.4% |
| R5c serial | 95.27 | 91.94 | 10.89 | 113.49 | 84.74 | 153.98 | +6.0% | +4.6% |
| R5 "async" (serial on CPU) | 95.75 | 93.08 | 11.22 | 124.74 | 82.82 | 156.55 | +6.5% | +5.9% |
| R5c "async" (serial on CPU) | 96.10 | 93.21 | 10.76 | 123.48 | 83.30 | 144.54 | +6.9% | +6.0% |
| Decode both streams, serial | 17.08 | 15.93 | 4.96 | 23.68 | 11.35 | 46.15 | | |
| CRC-assisted, serial | 101.98 | 100.73 | 7.70 | 116.03 | 87.15 | 153.92 | +13.4% | +14.6% |
| CRC-assisted "async" (serial on CPU: R3, then R1, then both decodes) | 103.56 | 100.40 | 12.42 | 131.25 | 86.59 | 163.35 | +15.2% | +14.2% |

The R3 (CPU) mean in the mixed run is raised by one outlier of 579 ms. It is kept; the median is 79.56 ms. All times are in ms, each one a single tic/toc around the whole item. Statistics are recomputed from the raw CSVs and agree with MATLAB's printed table.

### T7f. Does Table II reproduce?

| Item | Table II | This Mac, separate loops (mean / median) | This Mac, mixed (mean / median) | Reproduces? |
|---|---|---|---|---|
| R1 | 3.69 ms | 4.07 / 4.07 | 4.59 / 4.49 | Close but not equal: +10% to +24% |
| R3 | 72.10 ms | 79.45 / 78.88 | 87.21 / 79.56 | **No**: +9% to +21% |
| LDPC | 9.12 ms | 9.52 / 9.57 | 8.29 / 8.13 | Close: −11% to +5% |
| R5 total | 85.06 ms (serial **sum**) | 94.56 / 92.60 (measured) | 95.11 / 93.52 (measured) | **No**: +9% to +12% |

- **None of the four values reproduces exactly.** R1, R3 and the R5 total are higher here. Part of the difference can come from the different slot (T7b; G 14976 vs 16224), and part from the conditions (other programs open). I cannot separate the two with these runs.
- The May R5 total was a sum of components. Here the measured serial R5 pipeline (94.56 ms) is close to the sum of its measured components (R1 + R3 + det_R5 + LDPC = 93.09 ms, separate loops). On a CPU, the serial sum is a fair estimate of serial latency.
- **On a CPU, R5's overhead over the R3-only pipeline is +5.8% to +9.8% (mean) and +6.4% to +8.5% (median), depending on protocol.** R5c's is +6.0% to +12.8% (mean) and +4.6% to +14.5% (median). Every mean is above 5%. One median is below 5%: R5c in the mixed order, +4.6%. The overhead is small because R3 dominates on a CPU (about 80 ms against about 4 ms for R1). On the Lenovo GPU, R3 drops to about 17–21 ms and the R5 overhead rises to +32.7% to +62.3% (`lenovo_report.md` §4). **The overhead percentage depends on the hardware that runs R3.** On this CPU it is close to 5% but above it by every mean. On the Lenovo GPU it is far above 5%.
- CRC-assisted reception (decode both streams) costs +13% to +27% over the R3-only pipeline here.

### T7g. CPU items comparable with the Lenovo (mean, ms; separate loops unless stated)

| Item | Mac M3 Ultra | Lenovo 2× Xeon 4210 |
|---|---|---|
| R1 | 4.07 | 13.66 (mixed 12.96) |
| R3 on CPU | 79.45 | 348.53 |
| det_R5 | 0.05 | 0.05 |
| det_R5c | 0.43 | 0.85 |
| LDPC decode | 9.52 | 8.63 |
| Decode both streams | 17.97 | 17.83 |

### T7h. Process-pool protocol: not measured

This protocol is optional in the README and is not in the handover's T7 list. One attempt was made (`L1_latency_mac('pools',100,10,'blocked')`). The 2-worker process pool did not start in 9 minutes (log: "Job Queued" from 18:42:45 to 18:50:48), so the run was stopped. On the author's instruction it was not retried and the MATLAB setup was not changed. **No concurrent R5 measurement exists from this Mac.** The log is kept as `log_pools_blocked.txt`.

### T7i. Output files

`~/paper3_mac_check/T7/results/mac_studio_cpu/L1_latency/` (read-only; renamed from `results/lenovo/` as the README asks). Logs are in `~/paper3_mac_check/T7/log_single_blocked.txt`, `log_single_mixed.txt` and `log_pools_blocked.txt`. A smoke test (1 warmup + 3 reps, `*_n3*`, `smoke_single.txt`) was run first and is not used.

| File | SHA-256 |
|---|---|
| raw_ms_single_blocked_subset_n100.csv | `0fd6cda927fe64ee46fdc9d69d143ec5f70f44baae5d6f38422fc3c1a236b4f3` |
| raw_ms_single_mixed_subset_n100.csv | `024138dbf6205170bad078178e7589e2cab2e17f8e1f66a1691c98a9046a34ff` |
| stats_single_blocked_subset_n100.csv | `babcb5a914f413e17919fa0addf937f02692003fe31dab58286f7283afdecd93` |
| stats_single_mixed_subset_n100.csv | `0fc05ae39f51e4bd08464951d2b7dcf742a2638ace847b58814e8ab443eea0b7` |
| L1_single_blocked_subset_n100.mat | `e299c47103698aa9f0729f1ad6e0ce619b979da3cf4a08e2bc6ebf9ef2079735` |
| L1_single_mixed_subset_n100.mat | `907d1df2184e47750a954ed870e3b426d2a9ba93eacdee8b54487fae26c82fd7` |

For reference, the May files behind Table II hold R1 mean 3.6855 ms, R3 72.1046 ms, LDPC 9.1226 ms, and R5 total 85.0638 ms as a serial sum (`session5b_log.txt`, measured at AddPos 0).

### T7j. Hashes against `lenovo_SHA256SUMS`

Of the 17 files listed, 4 are on this Mac, and **all 4 match**: R2025b `hGetAdditionalSystemParameters.m`, `hGetFeaturesAndLabels.m`, `DeepRx_2M.mat` and `STClipLayer.m`. The other 13 (the campaign scripts v3, `campaign_analyze.m`, check scripts and `preregistration_option_B.md`) do not exist on this Mac. The list is for campaign script v3; v4 is not in it.

---

## Cross-check against `lenovo_report.md` (18 Dec 2026)

The author attached the Lenovo report in this session. These are the points the Mac files can settle:

- **§8 / §9: "the original `session4_results.mat` would help".** Found (T2, T3). It confirms the Lenovo rerun exactly: 26.8 / 33.0 / 94.7% mean rollback, with the same operating SNRs. The 5.7% and 18.0% in the paper are not in it (T3d).
- **§8: R5v2 not found.** Found at `~/Documents/MATLAB/hGetFeaturesAndLabels_R5v2.m`. It is functionally the same as R5 (T3b), so the Lenovo's substitution of R5 was valid.
- **§8: `HARQEntity.m` taken from R2026a.** The R2025b copy used in May has SHA-256 `441fdf1d…2504` (T2). Compare it with the Lenovo copy. With `rvSeq = 0` the behaviour that matters (timeout on every failure, `NewData` every slot) is in lines 233–237 and 342 of the R2025b copy.
- **§7: latency slot configuration differs from the benchmark.** On this Mac, the CPU latency scripts that produced Table II (`session5b_latency_benchmark.m`, `session5c_latency_R5c.m`) build the slot through the R2025b `hGetAdditionalSystemParameters.m`. That helper sets `Carrier.NCellID = 0` (line 21, overriding the scripts' `NCellID = 1`) and `RxAntennaSize = [1 1 2 1 1]` (line 76). So the Mac CPU latency slot used the **same** cell ID and receive array as the BLER benchmark. It differs only in DMRS additional position: 0, not 1 (T6). The `[1 2 1 1 1]` / cell ID 1 configuration the Lenovo reports belongs to the GPU latency script (`untitled2.mlx` / `session5_full_gpu_v4.m`), which is not on this Mac.
- **§2: no all-GPU measurement.** Consistent with this Mac: `session5b_latency_benchmark.m` states "Apple Silicon, no GPU", and all Table II timings were CPU-only.
- **§7: training range.** Confirmed and extended in T5. SNR −4 to 32 dB and DMRS configuration types 1–2 are also randomised; modulation is fixed at 16-QAM (QPSK is out of the training set, 64-QAM is not representable); TDL-E is a validation-only profile.
- **§B, L2 ("run the frozen campaign script on the Mac").** Not done. The Mac handover forbids a BLER campaign here, and the campaign script was not provided in `~/paper3_mac_check/`. This needs the author's decision.

---

## Open items for the Lenovo / author

1. Where the 13 Table IV rollback values that differ from `session4_results.mat` came from. Nothing on this Mac produces them.
2. Whether any other machine or cloud folder holds the original `iCloud/6G/Paper 3/matlab/` folder. It is gone from this Mac's iCloud Drive.
3. T7 is complete (CPU, both protocols). The process-pool protocol was not measured and, by the author's decision, will not be.
4. The full Lenovo `code/campaign/SHA256SUMS` was compared in T7j (4 shared files, all match). A comparison the other way, with this Mac's `originals/SHA256SUMS`, needs to be done on the Lenovo.
