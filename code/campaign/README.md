# Campaign code

`campaign_run.m` is **version 5**, SHA-256 `9e3a2f737023673bac6d829be8d1f038524854e7dc9b1d107ae917eec106cbac`. It is the only version to use for new runs. Every result row carries the hash of the script that made it; `campaign_analyze.m` refuses to mix versions.

| Version | SHA-256 starts with | Change | Used for |
|---|---|---|---|
| v1 | 26c99dec | First version | Pilot, checks |
| v2 | 48b5440e | Scenarios C1 to C6 | Scenarios 1 to 22 (500,000 slots) |
| v3 | 06e05061 | Hidden impairments, scenarios 23 to 30 | "I2a, original pre-registered definition" (38,000 slots) |
| v4 | 6c721b19 | Amendments A1 and A2 (I2a, I4) | I1a to I4b (146,000 slots) |
| v5 | 9e3a2f73 | Three output columns: p_cw_R1LS, p_cw_R1LMMSE, p_cw_R3 | p_cw run (44,000 slots) |

Old versions are kept unchanged in `superseded/campaign_run_<hash>.m.txt`. The original I2a ran from an identical copy of v3 in `../campaign_v3_I2a_original/`.

**Checks between versions** (200 slots each, timing and hash columns excepted): v2 equals v1, v3 equals v2, v4 equals v2 in scenarios 1 to 22 and v3 in the five unchanged impaired scenarios, v5 equals v4 at baseline 10 dB. Details are in the report.

## Run

1. MATLAB R2026a with the 5G, Communications, Deep Learning and Parallel Computing Toolboxes, and a GPU.
2. Get the MathWorks files yourself; they are not in this repository. Their expected hashes are in `SHA256SUMS`. Place them in `../mathworks_example_R2025b/` (`hGetAdditionalSystemParameters.m`) and `../mathworks_example_R2026a/` (`DeepRx_2M.mat`).
3. From the `code` folder, check the files: `sha256sum -c campaign/SHA256SUMS` (Mac: `shasum -a 256 -c campaign/SHA256SUMS`).
4. Example: `campaign_run(Scenarios="baseline", SNRs=[8 10 12], Seeds=1, Workers=18)`

Seed of every slot: `1e8*scenarioIdx + 1e6*snrIdx + 1e3*seedIdx + slotIdx`.

## Files

- Campaigns: `coarse_scan.m`, `full_campaign.m`, `added_points.m`, `drift_campaign.m`, `drift_added.m`, `i2a_original.m`, `pcw_campaign.m`
- Analysis: `campaign_analyze.m`, `tau_ensemble.py`, `drift_report.py`, `drift_section.py`
- Checks: `check_records.py`, `check_refreeze.m`, `check_v3.m`, `check_v4.m`, `check_v5.m`, `check_impairments.m`, `i2a_pairing.py`, `pcw_check.py`, `tau_ensemble_check.m`, `verify_campaign.m`
