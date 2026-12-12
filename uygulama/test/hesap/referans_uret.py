"""Dart hesap motoru için referans sonuçları üretir (sunucunun scipy/statsmodels kodundan).

Çalıştırma (depo kökünden):
    sunucu/.venv/Scripts/python uygulama/test/hesap/referans_uret.py
Çıktı: uygulama/test/hesap/referans.json — test/hesap/hesap_test.dart bunu okur.
"""

from __future__ import annotations

import json
import sys
import warnings
from pathlib import Path

import numpy as np

KOK = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(KOK / "sunucu"))
from app.analizler import AnalizHatasi, calistir  # noqa: E402

warnings.filterwarnings("ignore")
rng = np.random.default_rng(20261211)


def r(*boyut, loc=0.0, scale=1.0, nd=3):
    return [round(float(v), nd) for v in rng.normal(loc, scale, boyut)]


a30, b30, c30 = r(30, loc=50, scale=10), r(30, loc=55, scale=12), r(30, loc=48, scale=9)
x40 = r(40, loc=10, scale=3)
y40 = [round(2.5 * x + float(e), 3) for x, e in zip(x40, rng.normal(0, 4, 40))]
z40 = r(40, loc=0, scale=5)
ussel = [round(float(v), 3) for v in rng.exponential(2.0, 60)]
sirali_bag = [1, 2, 2, 3, 3, 3, 4, 5, 5, 6, 7, 7]
kat1 = ["E", "K", "E", "E", "K", "K", "E", "K", "E", "E", "K", "E", "K", "K", "E", "E", "K", "E", "K", "E"]
kat2 = ["evet", "hayır", "evet", "evet", "evet", "hayır", "hayır", "hayır", "evet", "evet",
        "hayır", "evet", "hayır", "evet", "evet", "hayır", "hayır", "evet", "hayır", "evet"]
kat3 = [1, 2, 3, 1, 2, 3, 1, 2, 3, 3, 1, 2, 1, 1, 3, 2, 2, 3, 1, 2]

VERI = {
    "a": a30, "b": b30, "c": c30, "kisa_b": b30[:22],
    "x": x40, "y": y40, "z": z40, "ussel": ussel,
    "bag1": sirali_bag, "bag2": [3, 1, 4, 1, 5, 9, 2, 6, 5, 3, 5, 8],
    "kat1": kat1, "kat2": kat2, "kat3": kat3,
    "eksik": [1.5, None, "2,5", "3.25", "abc", 4, 5.5, None, 7, 8.75],
    "eksik2": [2, 3, 4, None, 6, 7, 9, 9, 10, 12],
    "sabit": [5, 5, 5, 5, 5],
    "aykiri": [1, 2, 2, 3, 3, 3, 4, 4, 5, 30, -20],
    "kucuk3": [1.0, 2.0, 4.0], "kucuk4": [3.1, 2.2, 5.9, 4.4], "kucuk5": [1, 3, 2, 8, 5],
    "kucuk6": [10, 12, 9, 15, 11, 30], "on1": r(11), "on2": r(12),
    "kenar": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    "buyuk_fark": [100 + v for v in r(25, scale=0.5)],
    # Aşama 8 sınır durumları
    "iki": [3.0, 7.5], "iki_b": [1.0, 2.0],
    "sabit2": [7, 7, 7], "sabit40": [5] * 40,
    "tam1": list(range(1, 11)), "tam2": list(range(4, 14)),
    "x_kat2": [2 * v for v in x40],
    "y_kesin": [round(3 * v + float(e), 6) for v, e in zip(x40, rng.normal(0, 0.01, 40))],
    "ayri1": r(20, loc=0, scale=1), "ayri2": r(20, loc=30, scale=1), "ayri3": r(20, loc=60, scale=1),
    "guclu1": ["A"] * 190 + ["B"] * 10 + ["A"] * 10 + ["B"] * 190,
    "guclu2": ["x"] * 200 + ["y"] * 200,
    "buyuk": r(5001, loc=0, scale=1),
}

DURUMLAR = [
    ("tanimlayici", {"sutunlar": ["a", "ussel", "eksik", "sabit", "aykiri"]}),
    *[("normallik", {"sutun": s}) for s in
      ["a", "ussel", "kucuk3", "kucuk4", "kucuk5", "kucuk6", "on1", "on2", "x", "aykiri", "eksik"]],
    ("t_tek", {"sutun": "a", "mu": 50}),
    ("t_tek", {"sutun": "buyuk_fark", "mu": 0}),
    ("t_tek", {"sutun": "ussel", "mu": 2.2}),
    ("t_bagimsiz", {"sutun1": "a", "sutun2": "kisa_b"}),
    ("t_bagimsiz", {"sutun1": "ussel", "sutun2": "c"}),
    ("t_eslestirilmis", {"sutun1": "a", "sutun2": "b"}),
    ("t_eslestirilmis", {"sutun1": "eksik", "sutun2": "eksik2"}),
    ("anova", {"sutunlar": ["a", "b", "c"]}),
    ("anova", {"sutunlar": ["a", "kisa_b"]}),
    ("ki_kare", {"sutun1": "kat1", "sutun2": "kat2"}),
    ("ki_kare", {"sutun1": "kat3", "sutun2": "kat2"}),
    ("ki_kare", {"sutun1": "kat3", "sutun2": "kat3"}),
    ("korelasyon", {"x": "x", "y": "y", "yontem": "pearson"}),
    ("korelasyon", {"x": "x", "y": "z", "yontem": "pearson"}),
    ("korelasyon", {"x": "bag1", "y": "bag2", "yontem": "spearman"}),
    ("korelasyon", {"x": "x", "y": "y", "yontem": "spearman"}),
    ("korelasyon", {"x": "eksik", "y": "eksik2", "yontem": "pearson"}),
    ("regresyon", {"y": "y", "x": ["x"]}),
    ("regresyon", {"y": "y", "x": ["x", "z"]}),
    ("regresyon", {"y": "eksik2", "x": ["eksik"]}),
    ("histogram", {"sutun": "a", "kutu_sayisi": 7}),
    ("histogram", {"sutun": "kenar", "kutu_sayisi": 10}),
    ("histogram", {"sutun": "kenar", "kutu_sayisi": 3}),
    ("histogram", {"sutun": "sabit", "kutu_sayisi": 4}),
    ("kutu", {"sutunlar": ["aykiri", "a", "eksik"]}),
    ("sacilim", {"x": "x", "y": "y"}),
    ("sacilim", {"x": "eksik", "y": "eksik2"}),
    # Aşama 8: n = 2, sabit sütun, doğrusal bağımlılık, çok küçük p, büyük n
    ("tanimlayici", {"sutunlar": ["iki", "kucuk3", "kucuk4"]}),
    ("t_tek", {"sutun": "iki", "mu": 0}),
    ("t_bagimsiz", {"sutun1": "iki", "sutun2": "iki_b"}),
    ("t_bagimsiz", {"sutun1": "sabit", "sutun2": "a"}),
    ("t_eslestirilmis", {"sutun1": "iki", "sutun2": "iki_b"}),
    ("anova", {"sutunlar": ["sabit", "a"]}),
    ("anova", {"sutunlar": ["ayri1", "ayri2", "ayri3"]}),
    ("korelasyon", {"x": "x", "y": "y_kesin", "yontem": "pearson"}),
    ("korelasyon", {"x": "x", "y": "y_kesin", "yontem": "spearman"}),
    ("ki_kare", {"sutun1": "guclu1", "sutun2": "guclu2"}),
    ("regresyon", {"y": "y_kesin", "x": ["x"]}),
    ("regresyon", {"y": "y", "x": ["x", "z"], "alfa": 0.01}),
    ("normallik", {"sutun": "buyuk"}),
    ("sacilim", {"x": "x", "y": "sabit40"}),
    ("t_tek", {"sutun": "sabit", "mu": 5}),
    ("t_bagimsiz", {"sutun1": "sabit", "sutun2": "sabit2"}),
    ("t_eslestirilmis", {"sutun1": "tam1", "sutun2": "tam2"}),
    ("anova", {"sutunlar": ["sabit", "sabit2"]}),
    ("korelasyon", {"x": "x", "y": "sabit40", "yontem": "pearson"}),
    ("korelasyon", {"x": "sabit40", "y": "x", "yontem": "spearman"}),
    ("regresyon", {"y": "sabit40", "x": ["x"]}),
    ("regresyon", {"y": "y", "x": ["x", "sabit40"]}),
    ("regresyon", {"y": "y", "x": ["x", "x_kat2"]}),
    ("sacilim", {"x": "sabit40", "y": "x"}),
    ("normallik", {"sutun": "iki"}),
    # hata mesajları
    ("t_tek", {"sutun": "yok", "mu": 0}),
    ("t_eslestirilmis", {"sutun1": "a", "sutun2": "kisa_b"}),
    ("anova", {"sutunlar": ["a"]}),
    ("ki_kare", {"sutun1": "kat1", "sutun2": "sabit"}),
    ("korelasyon", {"x": "kucuk3", "y": "eksik", "yontem": "pearson"}),
]

cikti = []
for ad, p in DURUMLAR:
    kayit = {"ad": ad, "parametreler": p}
    try:
        kayit["sonuc"] = calistir(ad, VERI, p)
    except AnalizHatasi as e:
        kayit["hata"] = str(e)
    cikti.append(kayit)

from scipy import special, stats  # noqa: E402

dagilim = []
for t, sd in [(0.5, 3), (2.1, 10), (-3.7, 4.5), (12.0, 30), (40.0, 100), (1e-3, 1)]:
    dagilim.append({"f": "tIkiYonlu", "x": [t, sd], "d": float(2 * stats.t.sf(abs(t), sd))})
for f, d1, d2 in [(1.2, 2, 27), (4.5, 3, 40.5), (25.0, 1, 8), (0.3, 5, 5), (80.0, 4, 200)]:
    dagilim.append({"f": "fUst", "x": [f, d1, d2], "d": float(stats.f.sf(f, d1, d2))})
for x, k in [(0.5, 1), (3.84, 1), (12.3, 4), (60.0, 10), (150.0, 3), (0.01, 7)]:
    dagilim.append({"f": "kiKareUst", "x": [x, k], "d": float(stats.chi2.sf(x, k))})
for z in [-8.0, -2.5, -0.3, 0.0, 1.96, 6.0]:
    dagilim.append({"f": "normalBdf", "x": [z], "d": float(special.ndtr(z))})
for p in [1e-12, 1e-5, 0.01, 0.3, 0.5, 0.975, 0.999999]:
    dagilim.append({"f": "normalTers", "x": [p], "d": float(special.ndtri(p))})
for a, b, x in [(0.5, 0.5, 0.2), (3, 7, 0.4), (40, 0.5, 0.9), (2.5, 2.5, 0.01)]:
    dagilim.append({"f": "betaI", "x": [a, b, x], "d": float(special.betainc(a, b, x))})

hedef = Path(__file__).with_name("referans.json")
hedef.write_text(json.dumps({"veri": VERI, "durumlar": cikti, "dagilimlar": dagilim},
                            ensure_ascii=False, indent=1), encoding="utf-8")
print(f"{len(cikti)} durum yazıldı: {hedef}")
