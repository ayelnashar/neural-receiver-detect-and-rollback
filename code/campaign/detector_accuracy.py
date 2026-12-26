"""Accuracy and rollback split of R5 and R5c, from the campaign summaries.

Reads summary_points.csv and crossings_bootstrap.csv of the three campaigns and
writes results/lenovo/detectors/detector_accuracy.csv, one row per scenario,
SNR, detector and fallback. Rates are in percent of all slots, except accuracy.

rescued      rolled back, R1 decodes, R3 fails
harmful      rolled back, R3 decodes, R1 fails
unnecessary  rolled back, both decode or both fail
false_trust  R3 kept and fails, R1 decodes
accuracy     correct choices in percent of the slots where exactly one decodes
"""
import csv, os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'results', 'lenovo')
SETS = [('campaign', {}), ('I2a_original/campaign', {'I2a': 'I2a (original)'}), ('drift/campaign', {'I2a': 'I2a (amended)'})]


def rows(path):
    with open(path, newline='') as f:
        return list(csv.DictReader(f))


out = []
for folder, names in SETS:
    points = rows(os.path.join(ROOT, folder, 'summary_points.csv'))
    cross = {r['scenario']: r for r in rows(os.path.join(ROOT, folder, 'crossings_bootstrap.csv'))}
    table = {(p['scenario'], float(p['snr_dB']), p['rule']): p for p in points}
    keys = list(dict.fromkeys((s, x) for s, x, _ in table))
    grid = {}
    for s, x in keys:
        grid.setdefault(s, []).append(x)
    for s, x in keys:
        for fb in ('LS', 'LMMSE'):
            n = int(table[s, x, 'R3']['slots'])
            count = lambda rule, col='BLER': round(float(table[s, x, rule][col]) * n)
            e1, e3, both = count('R1' + fb), count('R3'), count('CRC_' + fb)
            one = e1 + e3 - 2 * both
            for det in ('R5', 'R5c'):
                rule = det + '_' + fb
                rb, harm, trust = (count(rule, c) for c in ('rollback', 'harmfulRollback', 'falseTrust'))
                rescued = e3 - both - trust
                assert count(rule) == both + trust + harm
                c = cross[s].get(rule, '')
                c = float(c) if c not in ('', 'NaN', 'nan') else None
                at = min(grid[s], key=lambda v: abs(v - c)) if c is not None else max(grid[s])
                pct = lambda k: '%.2f' % (100 * k / n)
                out.append([names.get(s, s), '%g' % x, det, fb, n, pct(count(rule)), pct(rb), pct(rescued), pct(harm),
                            pct(rb - rescued - harm), pct(trust), one, one - trust - harm,
                            '%.2f' % (100 * (one - trust - harm) / one) if one else '', int(at == x)])

os.makedirs(os.path.join(ROOT, 'detectors'), exist_ok=True)
with open(os.path.join(ROOT, 'detectors', 'detector_accuracy.csv'), 'w', newline='') as f:
    w = csv.writer(f)
    w.writerow(['scenario', 'snr_dB', 'detector', 'fallback', 'slots', 'BLER', 'rollback', 'rescued', 'harmful',
                'unnecessary', 'false_trust', 'slots_one_decodes', 'slots_correct', 'accuracy', 'operating_point'])
    w.writerows(out)
print(len(out), 'rows')
