# Pre-registration: Option B, hidden-drift extension

## Part 1. Text as received on 18 December 2026, before any run (verbatim)

```text
Option B: hidden-drift extension. Pre-registered on 18 Dec 2026 before any run;
nothing below may be changed after results are seen, except adding SNR points
to complete the +/-2 dB windows (disclose as before).

1. Script v3. Add one impairment stage, applied to the received signal so that
   all four receivers see the same impaired grid. It must be OFF for scenarios
   1-22. Re-freeze, publish the SHA-256, and verify that v3 reproduces the v2
   records for baseline at 10 dB, seed 1, bit for bit (timing and hash columns
   excepted). All random draws come from the slot's seeded global stream.
   R0 keeps the perfect channel estimate (genie channel, impaired signal);
   state this in the report.

2. Scenarios 23-30, all on the baseline (CDL-C, 300 ns, 5 Hz, 16-QAM, AddPos 1),
   two levels per impairment:
   I1a/I1b  residual carrier frequency offset: 300 Hz / 750 Hz
            (0.02 / 0.05 of the subcarrier spacing), constant over the slot
   I2a/I2b  timing error relative to the perfect timing estimate:
            early by 0.5 x CP length (inside the CP) / late by 0.25 x CP length (ISI)
   I3a/I3b  oscillator phase noise, Wiener model, 3 dB linewidth 200 Hz / 1 kHz
   I4a/I4b  narrowband interference: Gaussian, on 6 contiguous PRBs at a random
            position per slot, signal-to-interference ratio on those PRBs
            10 dB / 0 dB; not included in any receiver's noise estimate

3. Analysis: unchanged rules and metrics (R3, R1-LS, R1-LMMSE, R5, R5c, CRC,
   G1, G1q, G2, H5, H5c, LS and LMMSE fallback), with tau = 0.05 and the R5c
   rule fixed. G1 equals R3 in all eight scenarios, because the configuration
   is inside the envelope.

4. Pre-registered question: in any of the eight scenarios, does any
   output-based rule (R5, R5c, H5, H5c) reach 10% BLER at a lower SNR than G1,
   with a 95% paired bootstrap interval of the difference above zero? Report
   the answer per scenario and rule, together with the CRC rule as the upper
   bound. Also report where R3 fails or loses against R1.

5. Procedure: coarse scan, then the full campaign (0.5 dB grid within +/-2 dB
   of every crossing, 10 seeds x 200 slots). If the full campaign projects
   at 3 h or less, start it without waiting; otherwise stop and report.
```

## Part 2. Implementation choices, fixed on 18 December 2026, 18:17 +0400 before any BLER result of scenarios 23 to 30

Script v3: `code/campaign/campaign_run.m`, SHA-256 `06e05061be39471f88541d35eeb9ba2324a3bb844b931d505a6e29a82386a429`.
Analysis: `campaign_analyze.m`, SHA-256 `db187bd975bdbd1b6b9ae2e152bdb0eb707093b27d813aa9944837d6fed84a44` (unchanged).
Only the impairment stage alone (known signal, no receiver) and baseline at 10 dB had been run when this was written.

1. **Phase reference.** Frequency offset and phase noise have zero phase at the start of the slot. R0 uses the genie channel of the unimpaired link, so it does not follow the phase, the timing shift or the interference. R0 is therefore not an upper bound in these scenarios.
2. **Frequency offset and phase noise** multiply the complete received signal (signal plus noise).
3. **Timing.** The CP is 36 samples: early 18, late 9. In I2a and I2b the FFT window starts at the end of the CP before the shift. With the toolbox default (window starting half a CP early) "late by 0.25 CP" would stay inside the CP, which contradicts "ISI" in the text. Nothing follows the slot: after a late shift, the last symbol sees the channel tail and noise, not a next slot.
4. **Phase noise.** Wiener process per sample, increment variance 2*pi*linewidth/sample rate.
5. **Interference.** Complex Gaussian, independent on every resource element and antenna of 6 contiguous PRBs, all 14 symbols, start PRB uniform in 0 to 20. The SIR uses the noise-free received power on those PRBs in that slot, averaged over both antennas.
6. **Noise estimate.** For I4a and I4b the noise variance given to the equaliser and demapper of R1-LS and R1-LMMSE comes from the same grid without the interference; for R0 it is the true noise variance. The channel estimates, and the Doppler and delay estimates used by G2, come from the impaired grid. R3 takes no noise estimate.
7. **Coarse scan.** -2 to 30 dB in 2 dB steps, 200 slots, seed index 99. The upper end is 30 dB instead of 18 dB, because impaired receivers may cross late or level off.
8. **No crossing.** A rule without a crossing in the scan is reported as such. A scenario in which nothing crosses is run at 18, 24 and 30 dB with the full 2000 slots.
9. **Question 4.** "Yes" needs a 95% paired bootstrap interval of SNR(G1) minus SNR(rule) entirely above zero. If G1 has no crossing and a rule has one, no interval exists; this is reported separately as "G1 fails, rule reaches 10%". H5 and H5c equal R5 and R5c here, because G1 never triggers. Intervals are not corrected for the number of comparisons; this will be stated.

## Part 3. Amendments A1 to A4, recorded on 18 December 2026, 18:29:35 +0400

### Text as received (verbatim)

```text
Amendments to the pre-registration, made before any scan result has been read.
Record them with a timestamp in the pre-registration file and do not open the
I2a or I4 scan output before doing so.

A1. Timing (I2). All shifts are relative to the default receiver window used in
    every other scenario (nrOFDMDemodulate default, window starting at the
    middle of the CP).
    I2a: early by 0.25 x CP (9 samples) relative to the default window.
    I2b: unchanged as implemented (late by 0.25 x CP past the end of the CP,
    i.e. 0.75 x CP late relative to the default window); relabel it that way.
    As implemented, I2a equals the default window and is not an impairment.
A2. Interference (I4). No receiver is told about the interference: each uses
    its normal noise estimator unchanged (R1-LS and R1-LMMSE from DMRS residuals,
    exactly as in scenarios 1-22), with no interference-aware processing.
    Remove the clean noise value.
A3. Choices 3 and 4 are accepted as implemented.
A4. If G1 (R3) has no 10% crossing up to 30 dB but another rule has one, count
    that rule as better than G1 for the pre-registered question. Report the BLER
    of both at the highest SNR, with Wilson intervals.

Freeze the result as script v4, publish its SHA-256, and verify bit for bit:
scenarios 1-22 against v2, and I1a/I1b, I2b, I3a/I3b against v3 (baseline
10 dB, seed 1, 200 slots). Rerun the coarse scan for I2a, I4a and I4b only,
discard the v3 coarse output for those three, and list the change as a
pre-result amendment in the report.
```

### What had already been seen when the amendments arrived

The text says no scan result had been read. That does not hold for this session:

- 18:25:43: the v3 coarse scan of all eight scenarios finished.
- About 18:26: this session opened its summary, including I2a, I4a and I4b, and started the v3 full campaign (log opened 18:26:57).
- A summary of the v3 scan for all eight scenarios was then sent to the author in the chat. The amendments arrived after that message and before 18:28:55.
- Whether the author had read that message when writing the amendments is not known to this session.

A1, A2 and A4 are therefore recorded as **amendments made after the v3 coarse scan had been opened and reported, and before any full-campaign result was analysed**. They are not recorded as pre-result amendments.

What the v3 scan showed for the three changed scenarios (200 slots per point):

- I2a: R3 had no 10% crossing; BLER 0.96 at 30 dB. R1-LS, R1-LMMSE, R5 and R5c crossed.
- I4a: all receivers crossed between 8 and 12 dB or close to it.
- I4b: no receiver crossed; at 30 dB R3 and R5 0.20, R5c 0.69 to 0.73, R1 0.74 to 0.79.

Effect of A4: under item 9 of Part 2, the v3 result for I2a would have been reported separately; under A4 it counts as "better than G1".

### Technical notes on A1

- The v3 I2a was an impairment. Its FFT window sits where the default window sits, but the default demodulator removes the phase ramp that this position causes and v3 left it in: 18 samples, measured by check_impairments.m. The receivers therefore saw a different grid.
- In v4, I2a moves the window 9 samples earlier than the default and leaves a ramp of 9 samples. It starts 9 samples into the CP, so delayed paths of the previous symbol can enter: it may include some ISI.
- I2b stays as implemented. Its window starts 27 samples (0.75 CP) after the default window, but its uncorrected ramp is 9 samples, not 27, because the ramp is counted from the end of the CP. The new label describes the window position only.

### Further choices, fixed now

- Where R3 has no crossing in the scan, 30 dB is added to the grid, so that A4 is reported with 2000 slots per receiver. The full campaign decides whether a crossing exists.
- All eight scenarios are run with v4, so that the campaign has one script version. The v3 campaign was stopped during I1a; its files are archived and not used.
- The v3 scan output for I2a, I4a and I4b is not used for any result or grid. It is archived, not deleted, because it had been seen.

## Part 4. Script v4 frozen on 18 December 2026, 18:43:05 +0400, before the v4 scan

`campaign_run.m` v4, SHA-256 `6c721b198a61697acb53e1df833bcd936bca372d290b81bdc9b6d121e2a6f742`.

- Bit-for-bit check, seed 1, 200 slots each, timing and hash columns excepted: scenarios 1 to 22 identical to v2 (35 of 35 columns each) and I1a, I1b, I2b, I3a, I3b identical to v3 (39 of 39 columns each). The check used 10 dB. Five scenarios without a 10 dB point in the v2 campaign used the middle of their grid: C4 5, C5 7.5, chan_CDLD 4, chan_TDLE 7, mod_QPSK 3 dB.
- I2a measured on a known signal: 9 samples early, ramp 9 samples.

## Part 5. Full campaign started on 18 December 2026, 18:48:18 +0400

- The author asked to continue however long the campaign takes. This replaces the 3 h limit; the projection was 0.81 h, so the limit would not have applied.
- 69 SNR points, 138,000 slots, all with v4. Grid: `results/lenovo/drift/campaign_grid.csv`, SHA-256 `2b9d3cec1e3817f6fbe7a40d72a7ccf587fdbad02ba78046f3209357660c27b5`.
- The v4 scan of I2a, I4a and I4b was opened before this start. In it, R3 crosses 10% BLER in I2a, unlike in the v3 scan.

## Part 6. Campaign finished, recorded on 18 December 2026, 19:29:38 +0400

- Planned campaign: 138,000 slots in 0.56 h, no failed unit.
- Added after the planned results were seen, to complete the +/-2 dB windows: I1a 7.5 dB; I2b 19, 19.5 and 20 dB (8,000 slots, v4, same seeds).
- Results: `reports/lenovo_report.md`, section G.

## Part 7. Correction to amendment A1, and the original I2a added back; recorded on 18 December 2026, 19:51:06 +0400, before this run

- **A1 rested on an incorrect reading of the v3 implementation.** It said that I2a "equals the default window and is not an impairment". Only the window position equals the default. v3 left the 18-sample phase ramp of that position uncorrected, so I2a was an impairment, as pre-registered ("early by 0.5 x CP length, inside the CP").
- **A1 was made after the v3 coarse scan had been opened** (see Part 3).
- **Both versions are reported:** "I2a, original pre-registered definition" (script v3) and "I2a" (amended by A1, script v4).
- The decision to run the original version with the full protocol was made by the author on 18 December 2026, after the v4 full-campaign results and the v3 coarse scan of I2a had been seen. The scan had shown that R3 has no crossing there and that R5 and R5c cross.
- Protocol: script v3 unchanged (SHA-256 `06e05061be39471f88541d35eeb9ba2324a3bb844b931d505a6e29a82386a429`), scenario index 25 and the same seed rule, so its slots are paired with the v4 I2a. Coarse scan -2 to 30 dB in 2 dB steps, seed index 99, 200 slots; then 0.5 dB steps within +/-2 dB of every crossing, 10 seeds x 200 slots. If R3 has no crossing, 30 dB is added, as for the other scenarios (amendment A4). Output: `results/lenovo/I2a_original/`. Limit: stop and report if the projection exceeds 1 h.

## Part 8. Original I2a finished, recorded on 18 December 2026, 20:09:10 +0400

- Planned grid: 7 to 10.5 and 19 to 22.5 dB in 0.5 dB steps, plus 30 dB; 34,000 slots, projected 0.22 h.
- Added after the planned results were seen, to complete the +/-2 dB windows: 11 and 18.5 dB (4,000 slots). No crossing changed.
- All 38,000 records passed the check. The repeated coarse scan equals the first v3 scan in all 3,400 slots. The 18,000 slots common with the v4 I2a have the same seeds, channel reference, noise variance and block size.
- Results: `reports/lenovo_report.md`, G1 to G5.
