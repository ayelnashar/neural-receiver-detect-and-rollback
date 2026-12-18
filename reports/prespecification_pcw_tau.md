# Pre-specification: p_cw, tau sweep and ensembles

## Part 1. Text as received on 18 December 2026 (verbatim, tasks 1 and 2)

```text
1. Confidently-wrong-bit fraction p_cw (short new run, pre-specified now).
   Script v5 = v4 plus one output column per slot: p_cw_R3 = fraction of coded
   bits with |L_R3,i| > ln(4) AND sign(L_R3,i) disagreeing with the transmitted
   coded bit (R3 LLRs as already used, after descrambling, before LDPC). Also
   record the same quantity for R1-LS and R1-LMMSE (p_cw_R1LS, p_cw_R1LMMSE).
   Change nothing else. Re-freeze, publish the SHA-256, and verify bit for bit
   (all v4 columns) on baseline 10 dB, seed 1, 200 slots.
   Run: baseline and dmrs_2, SNR -2 to 18 dB in 2 dB steps, 10 seeds x 200
   slots, same seed rule and scenario indices as the campaign.
   Report per scenario and SNR: mean p_cw for each receiver with a 95% bootstrap
   interval over slots, plus the high-SNR plateau (mean over 12-18 dB).
   Save summary_pcw.csv. If the projection exceeds 30 min, stop and report.

2. Offline, from the saved records (no new simulation), all 31 scenarios
   (1-22, I1a to I4b, and the original I2a):
   a) tau sweep for the hard-disagreement rule R5 with LS and LMMSE fallback,
      tau in {0.01, 0.02, 0.05, 0.10, 0.20, 0.50}: SNR at 10% BLER with paired
      95% bootstrap intervals, and rollback / harmful rollback / false trust at
      each rule's operating point.
   b) two ensembles, with LS and LMMSE fallback: OR (trust R3 if R5 or R5c
      trusts it) and AND (trust R3 only if both do), tau = 0.05; same metrics.
   Save summary_tau.csv and summary_ensemble.csv, and verify them with a
   separate Python calculation as before.
```

## Part 2. Choices fixed on 18 December 2026, 20:42:48 +0400, before any p_cw, tau-sweep or ensemble result

What was already known: all campaign results of R5 at tau = 0.05 and of R5c. The other tau values, the ensembles and p_cw had not been computed here.

1. **p_cw.** Denominator: all G coded bits of the slot. An LLR below 0 means bit 1, as in the existing bit-error columns. The comparison is strict (|L| > ln 4).
2. **p_cw intervals.** Percentile bootstrap, 1000 resamples of the 2000 slots at each SNR, seed 20261220. Plateau: mean of the SNR points 12, 14, 16 and 18 dB (8000 slots), resampled within each SNR. The same resampled slots are used for the three receivers.
3. **Projection.** 2 x 11 x 2000 = 44,000 slots; 10 to 17 min at the 43 to 70 slots/s measured in earlier runs.
4. **R5(tau).** Use R1 if d > tau, else R3. OR uses R1 only if both R5 and R5c would; AND uses R1 if at least one would.
5. **Intervals.** Same paired bootstrap as the campaign (1000 resamples, pairing between all receivers and rules kept). The draws already used for the published intervals are kept and only split further, so tau = 0.05 must reproduce the published R5 intervals exactly. Paired gains are given over R3, G1, the own R1 and R5 at tau = 0.05; for the ensembles also over R5c.
6. **Operating point.** Simulated SNR nearest to the rule's own 10% crossing. Without a crossing, the highest simulated SNR is used and marked.
7. **Limits of the saved grids.** The grids were chosen for the earlier rules. A crossing whose +/-2 dB window is not fully simulated is marked. If the two points around a crossing are more than 0.5 dB apart, the crossing is not interpolated; only the bracket is reported.
8. **No correction for multiple comparisons.** tau = 0.05 stays the rule of the paper; the sweep is a sensitivity analysis and is not used to choose a new tau.

## Part 3. Script v5 frozen on 18 December 2026, 20:44:56 +0400, before the p_cw run

- `campaign_run.m` v5, SHA-256 `9e3a2f737023673bac6d829be8d1f038524854e7dc9b1d107ae917eec106cbac`. Difference to v4: three appended output columns (four lines), nothing else.
- Baseline, 10 dB, seed 1, 200 slots: all 35 v4 columns (timing and hash excepted) are bit-identical to v4.
- In every slot of that check, 0 <= p_cw <= raw bit error rate, and p_cw x G is a whole number.

## Part 4. Finished, recorded on 18 December 2026, 20:58:42 +0400

- p_cw: 44,000 slots in 0.18 h, no added points. Results: `reports/lenovo_report.md`, section H, and `results/lenovo/pcw/summary_pcw.csv`.
- The primary means and intervals of p_cw come from MATLAB, the check from Python. For the tau sweep and ensembles it is the other way round: Python writes the tables, because it holds the bootstrap of the published intervals, and MATLAB checks them. Results: section I and `results/lenovo/tau_ensemble/`.
- Item 7 (bracket wider than 0.5 dB) was never needed. Two crossings have an incomplete window: original I2a, tau 0.10, both fallbacks.
