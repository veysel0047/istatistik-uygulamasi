"""Olasılık Dağılımları modülü için scipy referans değerleri üretir.

    ..\\sunucu\\.venv\\Scripts\\python.exe test\\hesap\\olasilik_referans_uret.py
"""
import json
import math
import pathlib

from scipy import stats

# (ad, Dart parametreleri, scipy dağılımı, yoğunluk/bdf noktaları, ters için olasılıklar)
P = [1e-6, 0.001, 0.025, 0.05, 0.3, 0.5, 0.9, 0.975, 0.999, 1 - 1e-7]
DAGILIMLAR = [
    ("normal", [10, 2], stats.norm(10, 2), [-5, 4, 9.5, 10, 13, 25], P),
    ("t", [1], stats.t(1), [-30, -2, 0, 0.5, 4, 100], P[1:-1]),
    ("t", [5], stats.t(5), [-6, -2.015, 0, 1, 2.571, 12], P),
    ("t", [7.5], stats.t(7.5), [-3, 0.3, 2, 9], P),
    ("t", [200], stats.t(200), [-4, -1.96, 0, 2.6], P),
    ("ki_kare", [1], stats.chi2(1), [0.001, 0.5, 3.841, 20], P),
    ("ki_kare", [2], stats.chi2(2), [0, 0.1, 2, 5.991, 30], P),
    ("ki_kare", [10], stats.chi2(10), [0.5, 5, 18.307, 60], P),
    ("ki_kare", [150], stats.chi2(150), [100, 150, 179.6, 260], P),
    ("f", [1, 1], stats.f(1, 1), [0.01, 1, 161.4, 5000], P[1:-1]),
    ("f", [3, 12], stats.f(3, 12), [0, 0.2, 1, 3.49, 15], P),
    ("f", [10, 40], stats.f(10, 40), [0.3, 1, 2.08, 6], P),
    ("ustel", [0.5], stats.expon(scale=2), [0, 0.001, 1, 5.99, 40], P),
    ("duzgun", [2, 7], stats.uniform(2, 5), [1, 2, 3.3, 7, 8], P),
    ("binom", [10, 0.3], stats.binom(10, 0.3), [-1, 0, 2, 3, 7, 10, 11], P),
    ("binom", [500, 0.02], stats.binom(500, 0.02), [0, 5, 10, 25], P),
    ("binom", [20, 0.5], stats.binom(20, 0.5), [0, 10, 14, 20], P),
    ("poisson", [3.5], stats.poisson(3.5), [-1, 0, 3, 8, 20], P),
    ("poisson", [250], stats.poisson(250), [200, 250, 290, 400], P),
]


def sayi(v):
    """JSON'da NaN/sonsuz yok; Dart tarafı bu metinleri sayıya çevirir."""
    v = float(v)
    return v if math.isfinite(v) else str(v)


vakalar = []
for ad, prm, d, xler, pler in DAGILIMLAR:
    kesikli = hasattr(d.dist, "pmf")
    vakalar.append({
        "ad": ad,
        "parametreler": prm,
        "noktalar": [
            {
                "x": x,
                "yogunluk": sayi(d.pmf(x) if kesikli else d.pdf(x)),
                "bdf": sayi(d.cdf(x)),
                "ust": sayi(d.sf(x)),
            }
            for x in xler
        ],
        "ters": [{"p": p, "x": sayi(d.ppf(p))} for p in pler],
        "ortalama": sayi(d.mean()),
        "varyans": sayi(d.var()),
    })

hedef = pathlib.Path(__file__).with_name("olasilik_referans.json")
hedef.write_text(json.dumps(vakalar, indent=1), encoding="utf-8")
print(f"{len(vakalar)} dağılım yazıldı: {hedef}")
