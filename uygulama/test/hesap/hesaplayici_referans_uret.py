"""İstatistiksel Hesaplayıcılar için scipy/statsmodels referans değerleri üretir.

    ..\\sunucu\\.venv\\Scripts\\python.exe test\\hesap\\hesaplayici_referans_uret.py
"""
import json
import math
import pathlib

from scipy import stats
from statsmodels.stats.power import TTestIndPower, TTestPower
from statsmodels.stats.proportion import proportion_confint

ref = {"ortalama_ga": [], "oran_ga": [], "nct": [], "guc": [], "orneklem": [], "cohen_d": []}

for ort, s, n, g in [(73, 4.5947, 10, 0.95), (100, 15, 30, 0.99), (-2.5, 0.8, 2, 0.90), (5, 0, 12, 0.95)]:
    h = stats.t.ppf(1 - (1 - g) / 2, n - 1) * s / math.sqrt(n)
    ref["ortalama_ga"].append({"girdi": [ort, s, n, g], "alt": ort - h, "ust": ort + h})

for x, n, g in [(12, 40, 0.95), (0, 20, 0.95), (20, 20, 0.99), (1, 3, 0.90), (480, 1000, 0.95)]:
    a, u = proportion_confint(x, n, alpha=1 - g, method="wilson")
    ref["oran_ga"].append({"girdi": [x, n, g], "alt": a, "ust": u})

for t, df, nc in [(2.0, 9, 1.5), (-1.0, 5, 0.5), (2.1, 30, 3.0), (0.5, 3, -1.2), (-2.3, 20, -2.0),
                  (2.02, 38, 2.5), (1.67, 100, 0.0), (4.0, 15, 8.0), (1.96, 200, 12.0)]:
    ref["nct"].append({"girdi": [t, df, nc], "bdf": stats.nct.cdf(t, df, nc)})

for tur, d, n, alfa, cift in [("tek", 0.5, 30, 0.05, True), ("tek", 0.3, 50, 0.01, True), ("tek", 0.8, 10, 0.05, False),
                              ("bagimsiz", 0.5, 64, 0.05, True), ("bagimsiz", 0.2, 100, 0.05, True),
                              ("bagimsiz", 1.0, 8, 0.10, False), ("tek", -0.4, 40, 0.05, True)]:
    alt = "two-sided" if cift else "larger"
    if tur == "tek":
        guc = TTestPower().power(effect_size=d, nobs=n, alpha=alfa, alternative=alt)
    else:
        guc = TTestIndPower().power(effect_size=d, nobs1=n, alpha=alfa, ratio=1, alternative=alt)
    ref["guc"].append({"girdi": [tur, d, n, alfa, cift], "guc": float(guc)})

for tur, d, hedef, alfa, cift in [("tek", 0.5, 0.8, 0.05, True), ("bagimsiz", 0.5, 0.8, 0.05, True),
                                  ("bagimsiz", 0.2, 0.9, 0.05, True), ("tek", 0.8, 0.95, 0.01, False),
                                  ("bagimsiz", 1.2, 0.8, 0.05, False)]:
    alt = "two-sided" if cift else "larger"
    sinif = TTestPower() if tur == "tek" else TTestIndPower()
    n = sinif.solve_power(effect_size=d, alpha=alfa, power=hedef, alternative=alt)
    ref["orneklem"].append({"girdi": [tur, d, hedef, alfa, cift], "n_kesirli": float(n), "n": math.ceil(n)})

for m1, s1, n1, m2, s2, n2 in [(78, 8, 8, 65, 6, 10), (10, 2, 30, 10.5, 2.5, 25)]:
    sp = math.sqrt(((n1 - 1) * s1**2 + (n2 - 1) * s2**2) / (n1 + n2 - 2))
    ref["cohen_d"].append({"girdi": [m1, s1, n1, m2, s2, n2], "d": (m1 - m2) / sp})

hedef = pathlib.Path(__file__).with_name("hesaplayici_referans.json")
hedef.write_text(json.dumps(ref, indent=1), encoding="utf-8")
print("yazıldı:", hedef)
