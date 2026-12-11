import pytest
from fastapi.testclient import TestClient
from scipy import stats

from app.main import app

c = TestClient(app)

VERI = {
    "boy": [170, 165, 180, 175, 160, 172, 168, 185, None, 178],
    "kilo": [70, 60, 82, 75, 55, 71, 66, 90, 64, 80],
    "a": [5.1, 4.9, 5.6, 5.0, 5.3, 5.2, 4.8, 5.4],
    "b": [6.1, 5.9, 6.3, 6.0, 6.4, 5.8, 6.2, 6.0],
    "c": [5.5, 5.7, 5.6, 5.9, 5.4, 5.8, 5.6, 5.5],
    "cinsiyet": ["E", "K", "E", "E", "K", "K", "E", "E", "K", "K"],
    "sigara": ["V", "Y", "V", "Y", "Y", "Y", "V", "V", "Y", "Y"],
}


def iste(ad, **p):
    r = c.post(f"/analiz/{ad}", json={"veri": VERI, "parametreler": p})
    assert r.status_code == 200, r.text
    return r.json()["sonuc"]


def test_liste():
    adlar = {a["ad"] for a in c.get("/analizler").json()}
    assert {"tanimlayici", "t_bagimsiz", "anova", "regresyon", "histogram"} <= adlar


def test_tanimlayici_eksik_degeri_atlar():
    s = iste("tanimlayici", sutunlar=["boy"])["tablo"][0]
    assert s["n"] == 9
    assert s["ortalama"] == pytest.approx(172.555556, abs=1e-4)


def test_t_bagimsiz_scipy_ile_ayni():
    s = iste("t_bagimsiz", sutun1="a", sutun2="b")
    beklenen = stats.ttest_ind(VERI["a"], VERI["b"], equal_var=False)
    assert s["p"] == pytest.approx(beklenen.pvalue, abs=1e-6)
    assert "anlamlı" in s["yorum"]


def test_diger_testler_calisir():
    assert iste("t_tek", sutun="a", mu=5)["p"] is not None
    assert iste("t_eslestirilmis", sutun1="a", sutun2="b")["sd"] == 7
    assert iste("anova", sutunlar=["a", "b", "c"])["p"] < 0.05
    assert iste("normallik", sutun="kilo")["W"] > 0
    assert iste("ki_kare", sutun1="cinsiyet", sutun2="sigara")["sd"] == 1


def test_korelasyon_ve_regresyon():
    r = iste("korelasyon", x="boy", y="kilo", yontem="pearson")
    assert r["n"] == 9 and r["r"] > 0.9
    assert 0 < r["p"] < 1e-6, "çok küçük p değeri sıfıra yuvarlanmamalı"
    assert "p < 0.0001" in r["yorum"]
    reg = iste("regresyon", y="kilo", x=["boy"])
    assert reg["n"] == 9 and reg["r2"] == pytest.approx(r["r"] ** 2, abs=1e-6)


def test_grafikler():
    assert sum(iste("histogram", sutun="kilo", kutu_sayisi=4)["sayilar"]) == 10
    assert iste("kutu", sutunlar=["kilo"])["kutular"][0]["medyan"] == 70.5
    assert len(iste("sacilim", x="boy", y="kilo")["noktalar"]) == 9


def test_hatalar_anlasilir():
    r = c.post("/analiz/t_tek", json={"veri": VERI, "parametreler": {"sutun": "yok", "mu": 1}})
    assert r.status_code == 400 and "bulunamadı" in r.json()["detail"]
    assert c.post("/analiz/olmayan", json={"veri": {}}).status_code == 404


@pytest.mark.parametrize("ad, parametreler, eksik", [
    ("t_tek", {"sutun": "YOK", "mu": 1}, "YOK"),
    ("t_eslestirilmis", {"sutun1": "a", "sutun2": "YOK"}, "YOK"),
    ("ki_kare", {"sutun1": "cinsiyet", "sutun2": "YOK"}, "YOK"),
    ("korelasyon", {"x": "boy", "y": "YOK", "yontem": "pearson"}, "YOK"),
    ("regresyon", {"y": "kilo", "x": ["boy", "YOK"]}, "YOK"),
    ("sacilim", {"x": "YOK", "y": "kilo"}, "YOK"),
])
def test_eksik_sutun_adini_soyler(ad, parametreler, eksik):
    r = c.post(f"/analiz/{ad}", json={"veri": VERI, "parametreler": parametreler})
    assert r.status_code == 400
    assert r.json()["detail"] == f"'{eksik}' sütunu bulunamadı"


def test_farkli_uzunluktaki_sutunlar_anlasilir_hata():
    # a: 8 değer, boy: 10 değer
    r = c.post("/analiz/korelasyon", json={"veri": VERI, "parametreler": {"x": "a", "y": "boy"}})
    assert r.status_code == 400
    assert r.json()["detail"] == "Sütunlardaki değer sayıları eşit olmalı (a: 8, boy: 10)"


def test_csv_noktali_virgul():
    csv = "boy;kilo\n170;70\n180;80\n".encode()
    r = c.post("/dosya", files={"dosya": ("v.csv", csv, "text/csv")})
    assert r.status_code == 200
    assert r.json()["veri"] == {"boy": [170, 180], "kilo": [70, 80]}


def test_excel(tmp_path):
    import pandas as pd
    yol = tmp_path / "v.xlsx"
    pd.DataFrame({"x": [1, None, 3], "y": ["a", "b", "c"]}).to_excel(yol, index=False)
    r = c.post("/dosya", files={"dosya": ("v.xlsx", yol.read_bytes())})
    assert r.status_code == 200 and r.json()["veri"]["x"] == [1.0, None, 3.0]


def test_spss_deger_etiketleriyle(tmp_path):
    import pandas as pd
    import pyreadstat
    yol = tmp_path / "v.sav"
    df = pd.DataFrame({"puan": [12.5, None, 9.0], "cinsiyet": [1.0, 2.0, 1.0]})
    pyreadstat.write_sav(df, str(yol), variable_value_labels={"cinsiyet": {1.0: "Kadın", 2.0: "Erkek"}})
    r = c.post("/dosya", files={"dosya": ("anket.SAV", yol.read_bytes())})
    assert r.status_code == 200
    assert r.json()["veri"] == {"puan": [12.5, None, 9.0], "cinsiyet": ["Kadın", "Erkek", "Kadın"]}


def test_bozuk_spss_anlasilir_hata():
    r = c.post("/dosya", files={"dosya": ("v.sav", b"bu bir sav degil")})
    assert r.status_code == 400 and "okunamadı" in r.json()["detail"]
