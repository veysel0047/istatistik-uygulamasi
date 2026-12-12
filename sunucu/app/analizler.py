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


def _sabit_mi(x) -> bool:
    x = np.asarray(x, dtype=float)
    return bool(np.all(x == x[0]))


def _sabit_degil(x, sutun: str, ne: str) -> None:
    if _sabit_mi(x):
        raise AnalizHatasi(f"'{sutun}' sütunundaki değerlerin hepsi aynı; {ne} hesaplanamaz")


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
            # SPSS ve Excel'in örneklem düzeltmeli G1 / G2'si (n < 3 / n < 4 için tanımsız)
            "carpiklik": _f(stats.skew(x, bias=False)) if len(x) >= 3 else None,
            "basiklik": _f(stats.kurtosis(x, bias=False)) if len(x) >= 4 else None,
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
    sonuc = {"W": _f(w), "p": _f(p), "n": int(len(x)),
             "yorum": "Normal dağılmıyor (p < 0.05)." if p < 0.05 else "Normal dağılım varsayımı reddedilmedi."}
    if len(x) > 5000:
        sonuc["uyari"] = ("n > 5000: Shapiro-Wilk p değeri bu büyüklükte yaklaşıktır ve çok küçük sapmalar "
                          "bile anlamlı çıkar; Q-Q grafiği ve çarpıklık/basıklıkla birlikte değerlendir.")
    return sonuc


@analiz("t_tek", "Tek örneklem t-testi",
        "Ortalamanın belirli bir değerden farklı olup olmadığını test eder.",
        [SUTUN, {"ad": "mu", "tur": "sayi", "baslik": "Karşılaştırma değeri (μ)"}])
def t_tek(veri, sutun: str, mu: float):
    x = _sayisal(veri, sutun)
    _sabit_degil(x, sutun, "t-testi")
    t, p = stats.ttest_1samp(x, float(mu))
    return {"t": _f(t), "sd": len(x) - 1, "p": _f(p), "ortalama": _f(x.mean()),
            "cohen_d": _f((x.mean() - float(mu)) / x.std(ddof=1)), "yorum": _yorum(p)}


@analiz("t_bagimsiz", "Bağımsız iki örneklem t-testi",
        "İki grubun ortalamalarını karşılaştırır (Welch).",
        [{"ad": "sutun1", "tur": "sutun", "baslik": "1. grup"},
         {"ad": "sutun2", "tur": "sutun", "baslik": "2. grup"}])
def t_bagimsiz(veri, sutun1: str, sutun2: str):
    a, b = _sayisal(veri, sutun1), _sayisal(veri, sutun2)
    if _sabit_mi(a) and _sabit_mi(b):
        raise AnalizHatasi("İki gruptaki değerlerin hepsi aynı (varyans 0); t-testi hesaplanamaz")
    sonuc = stats.ttest_ind(a, b, equal_var=False)
    na, nb = len(a), len(b)
    sp = np.sqrt(((na - 1) * a.var(ddof=1) + (nb - 1) * b.var(ddof=1)) / (na + nb - 2))
    return {"t": _f(sonuc.statistic), "sd": _f(sonuc.df), "p": _f(sonuc.pvalue),
            "ortalama1": _f(a.mean()), "ortalama2": _f(b.mean()),
            "cohen_d": _f((a.mean() - b.mean()) / sp), "yorum": _yorum(sonuc.pvalue)}


@analiz("t_eslestirilmis", "Eşleştirilmiş t-testi",
        "Aynı kişilerin önce/sonra ölçümlerini karşılaştırır.",
        [{"ad": "sutun1", "tur": "sutun", "baslik": "Önce"},
         {"ad": "sutun2", "tur": "sutun", "baslik": "Sonra"}])
def t_eslestirilmis(veri, sutun1: str, sutun2: str):
    df = _cerceve(veri, {"a": sutun1, "b": sutun2}, en_az=2,
                  yetersiz="En az 2 eksiksiz eşleştirilmiş satır gerekli")
    fark = df["a"] - df["b"]
    if _sabit_mi(fark):
        raise AnalizHatasi("Bütün farklar aynı (farkların varyansı 0); t-testi hesaplanamaz")
    t, p = stats.ttest_rel(df["a"], df["b"])
    return {"t": _f(t), "sd": len(df) - 1, "p": _f(p), "ortalama_fark": _f(fark.mean()),
            "cohen_dz": _f(fark.mean() / fark.std(ddof=1)), "yorum": _yorum(p)}


@analiz("anova", "Tek yönlü ANOVA",
        "İkiden fazla grubun ortalamalarını karşılaştırır.",
        [{"ad": "sutunlar", "tur": "sutunlar", "baslik": "Gruplar (her sütun bir grup)"}])
def anova(veri, sutunlar: list[str]):
    if len(sutunlar) < 2:
        raise AnalizHatasi("ANOVA için en az 2 grup seçmelisin")
    gruplar = [_sayisal(veri, s) for s in sutunlar]
    if all(_sabit_mi(g) for g in gruplar):
        raise AnalizHatasi("Grupların içinde hiç değişkenlik yok (her grupta değerler aynı); F hesaplanamaz")
    f, p = stats.f_oneway(*gruplar)
    hepsi = np.concatenate(gruplar)
    ss_arasi = sum(len(g) * (g.mean() - hepsi.mean()) ** 2 for g in gruplar)
    ss_toplam = ((hepsi - hepsi.mean()) ** 2).sum()
    return {"F": _f(f), "sd1": len(gruplar) - 1, "sd2": len(hepsi) - len(gruplar), "p": _f(p),
            "eta_kare": _f(ss_arasi / ss_toplam),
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
    chi2, p, sd, beklenen = stats.chi2_contingency(tablo)
    sonuc = {"ki_kare": _f(chi2), "sd": int(sd), "p": _f(p),
             "duzeltme": "Yates (2×2)" if sd == 1 else "Yok",
             "en_kucuk_beklenen": _f(beklenen.min()),
             "capraz_tablo": {"satirlar": list(tablo.index), "sutunlar": list(tablo.columns),
                              "degerler": tablo.values.tolist()},
             "yorum": _yorum(p)}
    # Cochran kuralı: beklenen frekansların en çok %20'si 5'ten küçük, hiçbiri 1'den küçük olmamalı
    kucuk, goze = int((beklenen < 5).sum()), beklenen.size
    if kucuk > 0.2 * goze or (beklenen < 1).any():
        sonuc["uyari"] = (f"{goze} gözenin {kucuk} tanesinde beklenen frekans 5'ten küçük; "
                          "χ² yaklaşımı güvenilir olmayabilir. "
                          "Kategorileri birleştirmeyi ya da 2×2 tabloda Fisher kesin testini düşün.")
    return sonuc


# ---------- korelasyon / regresyon ----------

@analiz("korelasyon", "Korelasyon",
        "İki değişken arasındaki doğrusal (Pearson) veya sıra (Spearman) ilişkisi.",
        [{"ad": "x", "tur": "sutun", "baslik": "X"}, {"ad": "y", "tur": "sutun", "baslik": "Y"},
         {"ad": "yontem", "tur": "secim", "baslik": "Yöntem", "secenekler": ["pearson", "spearman"]}])
def korelasyon(veri, x: str, y: str, yontem: str = "pearson"):
    df = _cerceve(veri, {"x": x, "y": y}, en_az=3, yetersiz="En az 3 eksiksiz satır gerekli")
    _sabit_degil(df["x"], x, "korelasyon")
    _sabit_degil(df["y"], y, "korelasyon")
    r, p = (stats.spearmanr if yontem == "spearman" else stats.pearsonr)(df["x"], df["y"])
    return {"r": _f(r), "p": _f(p), "n": len(df), "yontem": yontem, "yorum": _yorum(p)}


@analiz("regresyon", "Doğrusal regresyon",
        "Bir bağımlı değişkeni bir veya daha fazla bağımsız değişkenle açıklar (EKK).",
        [{"ad": "y", "tur": "sutun", "baslik": "Bağımlı (Y)"},
         {"ad": "x", "tur": "sutunlar", "baslik": "Bağımsız (X)"},
         {"ad": "alfa", "tur": "alfa", "baslik": "Anlamlılık düzeyi (α)"}])
def regresyon(veri, y: str, x: list[str], alfa: float = 0.05):
    df = _cerceve(veri, {k: k for k in [y, *x]}, en_az=len(x) + 2,
                  yetersiz="Bu kadar değişken için yeterli satır yok")
    _sabit_degil(df[y], y, "regresyon")
    for k in x:
        _sabit_degil(df[k], k, "regresyon")
    X = sm.add_constant(df[x], has_constant="add")
    if np.linalg.matrix_rank(X.to_numpy()) < X.shape[1]:
        raise AnalizHatasi("Bağımsız değişkenler birbirinin doğrusal birleşimi; birini çıkar")
    model = sm.OLS(df[y], X).fit()
    ga = model.conf_int(alpha=alfa)
    return {
        "katsayilar": [{"degisken": k, "katsayi": _f(model.params[k]), "std_hata": _f(model.bse[k]),
                        "t": _f(model.tvalues[k]), "p": _f(model.pvalues[k]),
                        "alt_ga": _f(ga.loc[k, 0]), "ust_ga": _f(ga.loc[k, 1])} for k in model.params.index],
        "guven": _f(1 - alfa),
        "r2": _f(model.rsquared), "duzeltilmis_r2": _f(model.rsquared_adj),
        "F": _f(model.fvalue), "F_p": _f(model.f_pvalue), "n": int(model.nobs),
        "yorum": _yorum(model.f_pvalue, alfa),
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
    if _sabit_mi(df["x"]):
        raise AnalizHatasi(f"'{x}' sütunundaki değerlerin hepsi aynı; regresyon doğrusu çizilemez")
    egim, kesisim = np.polyfit(df["x"], df["y"], 1)
    return {"grafik": "sacilim", "noktalar": df[["x", "y"]].round(6).values.tolist(),
            "egim": _f(egim), "kesisim": _f(kesisim)}
