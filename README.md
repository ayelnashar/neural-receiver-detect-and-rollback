# Neural receiver detect-and-rollback: simulation record

For the paper "When Does a 6G Neural Receiver Help? A Calibration-Drift Benchmark and Detect-and-Rollback Safety Framework" by Ayman Elnashar.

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
