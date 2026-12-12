"""Makine Öğrenmesi testlerinin bağımsız referansı: statsmodels, numpy ve elle yazılmış CART/Lloyd.
Kullanım: python ml_referans.py veri.csv  → JSON."""
import json, sys
import numpy as np
import pandas as pd
import statsmodels.api as sm

v = pd.read_csv(sys.argv[1])
out = {}

# Lojistik: statsmodels Logit
d = v[["x1", "x2", "x3", "ikili"]].dropna()
m = sm.Logit(d["ikili"], sm.add_constant(d[["x1", "x2", "x3"]])).fit(disp=0)
out["lojistik"] = {"b": m.params.tolist(), "se": m.bse.tolist(), "llf": m.llf, "llnull": m.llnull, "n": len(d)}

# PCA: korelasyon ve kovaryans matrisinin özdeğerleri / özvektörleri
X = v[["x1", "x2", "x3", "x4"]].dropna().to_numpy()
for ad, mat in [("pca_kor", np.corrcoef(X.T)), ("pca_kov", np.cov(X.T, ddof=1))]:
    w, vec = np.linalg.eigh(mat)
    o = np.argsort(w)[::-1]
    vecs = []
    for i in o:
        e = vec[:, i]
        e = -e if e[np.argmax(np.abs(e))] < 0 else e
        vecs.append(e.tolist())
    out[ad] = {"oz": w[o].tolist(), "vek": vecs}

# k-ortalamalar: ddof=1 standartlaştırma, 300 rastgele başlangıçlı Lloyd, en küçük iç kareler
B = v[["b1", "b2"]].dropna().to_numpy()
Z = (B - B.mean(0)) / B.std(0, ddof=1)
rng = np.random.default_rng(0)
en = np.inf
for _ in range(300):
    c = Z[rng.choice(len(Z), 3, replace=False)]
    for _ in range(300):
        e = ((Z[:, None, :] - c[None]) ** 2).sum(2).argmin(1)
        yeni = np.array([Z[e == k].mean(0) if (e == k).any() else c[k] for k in range(3)])
        if np.allclose(yeni, c):
            break
        c = yeni
    en = min(en, ((Z - c[e]) ** 2).sum())
out["kort"] = {"ic": en, "toplam": ((Z - Z.mean(0)) ** 2).sum()}

# Karar ağacı: Gini, en derin 3, en az yaprak 5; eşitlikte önce gelen değişken ve küçük eşik
d = v[["x1", "x2", "x3", "sinif"]].dropna()
A = d[["x1", "x2", "x3"]].to_numpy()
siniflar = sorted(d["sinif"].unique())
Y = np.array([siniflar.index(s) for s in d["sinif"]])

def gini(y):
    if len(y) == 0:
        return 0.0
    p = np.bincount(y, minlength=len(siniflar)) / len(y)
    return 1 - (p ** 2).sum()

def kur(idx, der):
    g = gini(Y[idx])
    if der >= 3 or g == 0 or len(idx) < 10:
        return {"sayilar": np.bincount(Y[idx], minlength=len(siniflar)).tolist()}
    en = None
    for j in range(A.shape[1]):
        deg = np.unique(A[idx, j])
        for a, b in zip(deg[:-1], deg[1:]):
            t = (a + b) / 2
            sol, sag = idx[A[idx, j] <= t], idx[A[idx, j] > t]
            if len(sol) < 5 or len(sag) < 5:
                continue
            k = g - (len(sol) * gini(Y[sol]) + len(sag) * gini(Y[sag])) / len(idx)
            if en is None or k > en[0] + 1e-12:
                en = (k, j, t, sol, sag)
    if en is None or en[0] <= 1e-12:
        return {"sayilar": np.bincount(Y[idx], minlength=len(siniflar)).tolist()}
    return {"j": en[1], "esik": en[2], "sol": kur(en[3], der + 1), "sag": kur(en[4], der + 1)}

out["agac"] = kur(np.arange(len(Y)), 0)
print(json.dumps(out))
