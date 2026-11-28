"""İstatistik analizleri.

Yeni analiz eklemek için: bir fonksiyon yazıp @analiz(...) ile işaretlemen yeterli.
Fonksiyon (veri: dict[str, list], **parametreler) alır ve JSON'a çevrilebilir dict döner.
"""

from __future__ import annotations

from typing import Any, Callable

import numpy as np
import pandas as pd
import statsmodels.api as sm
from scipy import stats

KAYIT: dict[str, dict[str, Any]] = {}


class AnalizHatasi(ValueError):
    """Kullanıcıya gösterilecek, anlaşılır hata."""


def analiz(ad: str, baslik: str, aciklama: str, parametreler: list[dict[str, Any]]):
    def sar(fn: Callable[..., dict]):
        KAYIT[ad] = {
            "ad": ad,
            "baslik": baslik,
            "aciklama": aciklama,
            "parametreler": parametreler,
            "fn": fn,
        }
        return fn

    return sar


def calistir(ad: str, veri: dict[str, list], parametreler: dict[str, Any]) -> dict:
    if ad not in KAYIT:
        raise AnalizHatasi(f"Bilinmeyen analiz: {ad}")
    return KAYIT[ad]["fn"](veri, **parametreler)


# ---------- yardımcılar ----------

def _sayisal(veri: dict[str, list], sutun: str) -> np.ndarray:
    if sutun not in veri:
        raise AnalizHatasi(f"'{sutun}' sütunu bulunamadı")
    seri = pd.to_numeric(pd.Series(veri[sutun]), errors="coerce").dropna()
    if len(seri) < 2:
        raise AnalizHatasi(f"'{sutun}' sütununda en az 2 sayısal değer olmalı")
    return seri.to_numpy(dtype=float)


def _cerceve(veri: dict[str, list], sutunlar: dict[str, str], *, en_az: int, yetersiz: str,
             sayisal: bool = True) -> pd.DataFrame:
    """Birden çok sütunu satır satır eşleştirip eksik satırları atar.

    sutunlar: {tablodaki ad: kullanıcının sütun adı}. Sütun yoksa veya sütun uzunlukları
    farklıysa anlaşılır hata verir; kalan satır sayısı en_az'dan azsa `yetersiz` mesajını verir.
    """
    for sutun in sutunlar.values():
        if sutun not in veri:
            raise AnalizHatasi(f"'{sutun}' sütunu bulunamadı")
    uzunluklar = {s: len(veri[s]) for s in sutunlar.values()}
    if len(set(uzunluklar.values())) > 1:
        ayrinti = ", ".join(f"{s}: {n}" for s, n in uzunluklar.items())
        raise AnalizHatasi(f"Sütunlardaki değer sayıları eşit olmalı ({ayrinti})")
    df = pd.DataFrame({ad: veri[s] for ad, s in sutunlar.items()})
    if sayisal:
        df = df.apply(pd.to_numeric, errors="coerce")
    df = df.dropna()
    if len(df) < en_az:
        raise AnalizHatasi(yetersiz)
    return df


def _f(x) -> float | None:
    if x is None:
        return None
    x = float(x)
    # 10 anlamlı basamak: çok küçük p değerleri sıfıra yuvarlanmaz, büyük sayılar da hassasiyet kaybetmez
    return None if np.isnan(x) or np.isinf(x) else float(f"{x:.10g}")


def _yorum(p: float, alfa: float = 0.05) -> str:
    p_metin = "p < 0.0001" if p < 0.0001 else f"p = {p:.4f}"
    if p < alfa:
        return f"{p_metin} (α = {alfa}): fark/ilişki istatistiksel olarak anlamlı."
    return f"{p_metin} (α = {alfa}): istatistiksel olarak anlamlı değil."


SUTUN = {"ad": "sutun", "tur": "sutun", "baslik": "Sütun"}


# ---------- tanımlayıcı ----------

@analiz("tanimlayici", "Tanımlayıcı istatistik",
        "Ortalama, medyan, standart sapma, çeyrekler, min/maks.",
        [{"ad": "sutunlar", "tur": "sutunlar", "baslik": "Sütunlar"}])
def tanimlayici(veri, sutunlar: list[str]):
    sonuc = []
    for s in sutunlar:
        x = _sayisal(veri, s)
        q1, med, q3 = np.percentile(x, [25, 50, 75])
        sonuc.append({
            "sutun": s,
            "n": int(len(x)),
            "ortalama": _f(x.mean()),
            "medyan": _f(med),
            "std_sapma": _f(x.std(ddof=1)),
            "varyans": _f(x.var(ddof=1)),
            "min": _f(x.min()),
            "q1": _f(q1),
            "q3": _f(q3),
            "maks": _f(x.max()),
            "carpiklik": _f(stats.skew(x)),
            "basiklik": _f(stats.kurtosis(x)),
        })
    return {"tablo": sonuc}


# ---------- hipotez testleri ----------

@analiz("normallik", "Normallik testi (Shapiro-Wilk)",
        "Verinin normal dağılıp dağılmadığını test eder.", [SUTUN])
def normallik(veri, sutun: str):
    x = _sayisal(veri, sutun)
    if len(x) < 3:
        raise AnalizHatasi("Shapiro-Wilk için en az 3 değer gerekli")
    w, p = stats.shapiro(x)
    return {"W": _f(w), "p": _f(p),
            "yorum": "Normal dağılmıyor (p < 0.05)." if p < 0.05 else "Normal dağılım varsayımı reddedilmedi."}


@analiz("t_tek", "Tek örneklem t-testi",
        "Ortalamanın belirli bir değerden farklı olup olmadığını test eder.",
        [SUTUN, {"ad": "mu", "tur": "sayi", "baslik": "Karşılaştırma değeri (μ)"}])
def t_tek(veri, sutun: str, mu: float):
    x = _sayisal(veri, sutun)
    t, p = stats.ttest_1samp(x, float(mu))
    return {"t": _f(t), "sd": len(x) - 1, "p": _f(p), "ortalama": _f(x.mean()), "yorum": _yorum(p)}


@analiz("t_bagimsiz", "Bağımsız iki örneklem t-testi",
        "İki grubun ortalamalarını karşılaştırır (Welch).",
        [{"ad": "sutun1", "tur": "sutun", "baslik": "1. grup"},
         {"ad": "sutun2", "tur": "sutun", "baslik": "2. grup"}])
def t_bagimsiz(veri, sutun1: str, sutun2: str):
    a, b = _sayisal(veri, sutun1), _sayisal(veri, sutun2)
    t, p = stats.ttest_ind(a, b, equal_var=False)
    return {"t": _f(t), "p": _f(p), "ortalama1": _f(a.mean()), "ortalama2": _f(b.mean()), "yorum": _yorum(p)}


@analiz("t_eslestirilmis", "Eşleştirilmiş t-testi",
        "Aynı kişilerin önce/sonra ölçümlerini karşılaştırır.",
        [{"ad": "sutun1", "tur": "sutun", "baslik": "Önce"},
         {"ad": "sutun2", "tur": "sutun", "baslik": "Sonra"}])
def t_eslestirilmis(veri, sutun1: str, sutun2: str):
    df = _cerceve(veri, {"a": sutun1, "b": sutun2}, en_az=2,
                  yetersiz="En az 2 eksiksiz eşleştirilmiş satır gerekli")
    t, p = stats.ttest_rel(df["a"], df["b"])
    return {"t": _f(t), "sd": len(df) - 1, "p": _f(p), "ortalama_fark": _f((df["a"] - df["b"]).mean()), "yorum": _yorum(p)}


@analiz("anova", "Tek yönlü ANOVA",
        "İkiden fazla grubun ortalamalarını karşılaştırır.",
        [{"ad": "sutunlar", "tur": "sutunlar", "baslik": "Gruplar (her sütun bir grup)"}])
def anova(veri, sutunlar: list[str]):
    if len(sutunlar) < 2:
        raise AnalizHatasi("ANOVA için en az 2 grup seçmelisin")
    gruplar = [_sayisal(veri, s) for s in sutunlar]
    f, p = stats.f_oneway(*gruplar)
    return {"F": _f(f), "p": _f(p),
            "ortalamalar": {s: _f(g.mean()) for s, g in zip(sutunlar, gruplar)}, "yorum": _yorum(p)}


@analiz("ki_kare", "Ki-kare bağımsızlık testi",
        "İki kategorik değişkenin ilişkili olup olmadığını test eder.",
        [{"ad": "sutun1", "tur": "sutun", "baslik": "1. değişken"},
         {"ad": "sutun2", "tur": "sutun", "baslik": "2. değişken"}])
def ki_kare(veri, sutun1: str, sutun2: str):
    df = _cerceve(veri, {"a": sutun1, "b": sutun2}, en_az=2, sayisal=False,
                  yetersiz="En az 2 eksiksiz satır gerekli")
    tablo = pd.crosstab(df["a"].astype(str), df["b"].astype(str))
    if tablo.shape[0] < 2 or tablo.shape[1] < 2:
        raise AnalizHatasi("Her değişkende en az 2 farklı kategori olmalı")
    chi2, p, sd, _ = stats.chi2_contingency(tablo)
    return {"ki_kare": _f(chi2), "sd": int(sd), "p": _f(p),
            "capraz_tablo": {"satirlar": list(tablo.index), "sutunlar": list(tablo.columns),
                             "degerler": tablo.values.tolist()},
            "yorum": _yorum(p)}


# ---------- korelasyon / regresyon ----------

@analiz("korelasyon", "Korelasyon",
        "İki değişken arasındaki doğrusal (Pearson) veya sıra (Spearman) ilişkisi.",
        [{"ad": "x", "tur": "sutun", "baslik": "X"}, {"ad": "y", "tur": "sutun", "baslik": "Y"},
         {"ad": "yontem", "tur": "secim", "baslik": "Yöntem", "secenekler": ["pearson", "spearman"]}])
def korelasyon(veri, x: str, y: str, yontem: str = "pearson"):
    df = _cerceve(veri, {"x": x, "y": y}, en_az=3, yetersiz="En az 3 eksiksiz satır gerekli")
    r, p = (stats.spearmanr if yontem == "spearman" else stats.pearsonr)(df["x"], df["y"])
    return {"r": _f(r), "p": _f(p), "n": len(df), "yontem": yontem, "yorum": _yorum(p)}


@analiz("regresyon", "Doğrusal regresyon",
        "Bir bağımlı değişkeni bir veya daha fazla bağımsız değişkenle açıklar (EKK).",
        [{"ad": "y", "tur": "sutun", "baslik": "Bağımlı (Y)"},
         {"ad": "x", "tur": "sutunlar", "baslik": "Bağımsız (X)"}])
def regresyon(veri, y: str, x: list[str]):
    df = _cerceve(veri, {k: k for k in [y, *x]}, en_az=len(x) + 2,
                  yetersiz="Bu kadar değişken için yeterli satır yok")
    model = sm.OLS(df[y], sm.add_constant(df[x])).fit()
    return {
        "katsayilar": [{"degisken": k, "katsayi": _f(model.params[k]), "std_hata": _f(model.bse[k]),
                        "t": _f(model.tvalues[k]), "p": _f(model.pvalues[k])} for k in model.params.index],
        "r2": _f(model.rsquared), "duzeltilmis_r2": _f(model.rsquared_adj),
        "F": _f(model.fvalue), "F_p": _f(model.f_pvalue), "n": int(model.nobs),
    }


# ---------- grafik verileri (çizimi telefon yapar) ----------

@analiz("histogram", "Histogram", "Değerlerin dağılımını gösterir.",
        [SUTUN, {"ad": "kutu_sayisi", "tur": "sayi", "baslik": "Aralık sayısı"}])
def histogram(veri, sutun: str, kutu_sayisi: int = 10):
    x = _sayisal(veri, sutun)
    sayilar, sinirlar = np.histogram(x, bins=int(kutu_sayisi))
    return {"grafik": "histogram", "sayilar": sayilar.tolist(), "sinirlar": [_f(v) for v in sinirlar]}


@analiz("kutu", "Kutu grafiği", "Medyan, çeyrekler ve aykırı değerleri gösterir.",
        [{"ad": "sutunlar", "tur": "sutunlar", "baslik": "Sütunlar"}])
def kutu(veri, sutunlar: list[str]):
    kutular = []
    for s in sutunlar:
        x = _sayisal(veri, s)
        q1, med, q3 = np.percentile(x, [25, 50, 75])
        iqr = q3 - q1
        alt, ust = q1 - 1.5 * iqr, q3 + 1.5 * iqr
        icerde = x[(x >= alt) & (x <= ust)]
        kutular.append({"sutun": s, "alt_biyik": _f(icerde.min()), "q1": _f(q1), "medyan": _f(med),
                        "q3": _f(q3), "ust_biyik": _f(icerde.max()),
                        "aykirilar": [_f(v) for v in x[(x < alt) | (x > ust)]]})
    return {"grafik": "kutu", "kutular": kutular}


@analiz("sacilim", "Saçılım grafiği", "İki değişkeni noktalar ve regresyon doğrusuyla gösterir.",
        [{"ad": "x", "tur": "sutun", "baslik": "X"}, {"ad": "y", "tur": "sutun", "baslik": "Y"}])
def sacilim(veri, x: str, y: str):
    df = _cerceve(veri, {"x": x, "y": y}, en_az=2, yetersiz="En az 2 eksiksiz satır gerekli")
    egim, kesisim = np.polyfit(df["x"], df["y"], 1)
    return {"grafik": "sacilim", "noktalar": df[["x", "y"]].round(6).values.tolist(),
            "egim": _f(egim), "kesisim": _f(kesisim)}
