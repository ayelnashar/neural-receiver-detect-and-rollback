# Neural receiver detect-and-rollback: simulation record

For the paper "When Does a Neural Receiver Help? Calibration-Drift Benchmarking and Fallback Rules for 5G/6G NR Uplink" by Ayman Elnashar.

Code, checks and summary results of the neural-receiver campaign run on the Lenovo PC in December 2026. Start with `reports/lenovo_report.md`.

| Folder | Content |
|---|---|
| `code/campaign/` | Campaign script v5, versions v1 to v4, analysis and check scripts, `SHA256SUMS` |
| `code/campaign_v3_I2a_original/` | Unchanged v3, used for "I2a, original pre-registered definition" |
| `code/lenovo/` | Scripts of the reproduction and latency phases |
| `reports/` | Final report, Option B pre-registration, p_cw and tau specification, Excel file with all results |
| `results/lenovo/campaign/` | Summaries of scenarios 1 to 22 (v2) |
| `results/lenovo/drift/campaign/` | Summaries of I1a to I4b (v4) |
| `results/lenovo/I2a_original/campaign/` | Summaries of the original I2a (v3) |
| `results/lenovo/pcw/` | `summary_pcw.csv` (v5) |
| `results/lenovo/detectors/` | `detector_accuracy.csv`: rollback split and accuracy of R5 and R5c in all scenarios, computed from the summaries with `code/campaign/detector_accuracy.py` |
| `results/lenovo/tau_ensemble/` | `summary_tau.csv`, `summary_ensemble.csv` (offline) |
| `results/lenovo/L1_latency/` | Latency: raw repetitions and statistics |
| `results/lenovo/drift_v3_superseded/` | First v3 scan of Option B, kept for disclosure |

## Both versions of I2a are reported

Amendment A1 changed I2a after the first scan had been opened, and rested on an incorrect reading of v3. The report therefore gives "I2a, original pre-registered definition" (v3) and "I2a" (amended, v4) side by side. The full run of the original was decided after its scan and the v4 results had been seen.

## Not in this repository

- **MathWorks material:** the example code, the DeepRx_2M network, and six scripts of ours that contain MathWorks example code (`hGetFeaturesAndLabels_R5.m`, `hGetFeaturesAndLabels_R5c.m`, `session5b_latency_benchmark.m`, `L0_session5_full_gpu_v4.m`, `L0c_R5_gpu.m`, and `L1_slot.m`, which `L1_latency.m` needs). `code/campaign/SHA256SUMS` lists the hashes of the MathWorks files the campaign uses, so some of its lines fail until those files are added.
- **Raw per-slot records** (728,000 rows): on the Lenovo PC in `results/lenovo`.
- **MATLAB data files** (`.mat`).

Files are stored byte for byte (`.gitattributes`), so the published hashes hold after cloning.

## Mac Studio

CPU latency measurements and forensic checks of the original files, made on 18 December 2026.

**Machine:** Apple M3 Ultra, 512 GB RAM, macOS 26.5.1, MATLAB R2025b Update 3. All timing is CPU only.

| Path | Contents |
|---|---|
| `reports/mac_report_v1.md` | Full report: environment, inventory, rollback check, soft-buffer evidence, training range, block sizes, latency |
| `results/mac_studio/T7_latency/` | Raw times, statistics and logs: separate loops and mixed order, each 10 warmup and 100 timed repetitions. `log_pools_blocked.txt` records a process-pool run that did not start, so it has no results |
| `results/mac_studio/forensics/` | Output of the forensic scripts, inventory and hashes of the original files, and the original session 4 and session 5b logs |
| `code/mac_studio/` | CPU-only version of the latency benchmark, and the two forensic scripts |
| `results/mac_studio/SHA256SUMS` | Hashes of all files above, with paths relative to the repository root |

- **Slot:** the latency runs used the Lenovo slot: DMRS additional position 1, receive array [1 2 1 1 1], cell ID 1.
- **Labels:** in the CSV files, `R3_GPU` ran on the CPU. The `async` items are serial on a CPU and are not concurrent measurements.
- **Session 4 logs:** `session4_log_full_run_1636.txt` is the complete benchmark run. `session4_log_aborted_prototype_1219.txt` is an earlier prototype run that was stopped.
- **Paths:** home folder paths in the copied files were replaced with `~`. `originals_SHA256SUMS.txt` lists the hashes of the original files, so logs changed in this way do not match it.
- **Not included:** MathWorks example code and the files containing it, the pretrained network and other `.mat`, `.mlx` and `.zip` files. `L1_latency_mac.m` needs `L1_slot_mac.m` and `R5_init.mat`, which are among the excluded files, so it does not run from this repository alone.
