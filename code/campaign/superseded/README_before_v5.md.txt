# Campaign code: single source

The only valid copy is this folder on the Lenovo. Do not edit a copy elsewhere. Every result row carries the SHA-256 of `campaign_run.m`; `campaign_analyze.m` refuses to mix versions.

Check before use: `sha256sum -c campaign/SHA256SUMS` (Mac: `shasum -a 256 -c campaign/SHA256SUMS`), run from the folder above `campaign`.

Copy to the Mac, keeping the layout: `campaign/`, `mathworks_example_R2025b/`, `mathworks_example_R2026a/DeepRx_2M.mat`, `original/`.

Mac comparison run (L2): `campaign_run(Scenarios="baseline", SNRs=[6 10 14], Seeds=1, Machine="mac")`

## Update, 18 December 2026

The text above describes an earlier version. Current state: `campaign_run.m` is v4 (scenarios 23 to 30, except the original I2a). Scenarios 1 to 22 ran with v2. "I2a, original pre-registered definition" ran with v3, kept unchanged in `../campaign_v3_I2a_original/`. Hashes: `SHA256SUMS`. Results and history: `reports/lenovo_report.md`, section G, and `reports/preregistration_option_B.md`.
