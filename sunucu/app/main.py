"""İstatistik sunucusu. Çalıştırma: uvicorn app.main:app --host 0.0.0.0 --port 8000"""

from __future__ import annotations

import io
import os
import tempfile
from typing import Any

import pandas as pd
from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

from .analizler import KAYIT, AnalizHatasi, calistir

app = FastAPI(title="İstatistik Sunucusu")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

AZAMI_DOSYA = 10 * 1024 * 1024  # 10 MB


class AnalizIstegi(BaseModel):
    veri: dict[str, list[Any]] = Field(description="Sütun adı -> değer listesi")
    parametreler: dict[str, Any] = {}


@app.get("/saglik")
def saglik():
    return {"durum": "ok"}


@app.get("/analizler")
def analizler():
    return [{k: v for k, v in a.items() if k != "fn"} for a in KAYIT.values()]


@app.post("/analiz/{ad}")
def analiz_yap(ad: str, istek: AnalizIstegi):
    if ad not in KAYIT:
        raise HTTPException(404, f"Bilinmeyen analiz: {ad}")
    try:
        return {"analiz": ad, "sonuc": calistir(ad, istek.veri, istek.parametreler)}
    except (AnalizHatasi, TypeError, ValueError) as e:
        raise HTTPException(400, str(e)) from e


def _spss_oku(icerik: bytes) -> pd.DataFrame:
    """SPSS .sav dosyasını okur; değer etiketleri (1 = "Kadın" gibi) uygulanır.

    pyreadstat dosya yolu ister; geçici dosya okunduktan hemen sonra silinir.
    """
    import pyreadstat

    fd, yol = tempfile.mkstemp(suffix=".sav")
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(icerik)
        df, _ = pyreadstat.read_sav(yol, apply_value_formats=True)
    finally:
        os.remove(yol)
    # Etiketli sütunlar pandas Categorical olur; JSON'a düz değer gitsin.
    for c in df.columns:
        if isinstance(df[c].dtype, pd.CategoricalDtype):
            df[c] = df[c].astype(object)
    return df


@app.post("/dosya")
async def dosya_yukle(dosya: UploadFile = File(...)):
    icerik = await dosya.read()
    if len(icerik) > AZAMI_DOSYA:
        raise HTTPException(413, "Dosya 10 MB'tan büyük olamaz")
    ad = (dosya.filename or "").lower()
    try:
        if ad.endswith((".xlsx", ".xls")):
            df = pd.read_excel(io.BytesIO(icerik))
        elif ad.endswith(".sav"):
            df = _spss_oku(icerik)
        elif ad.endswith((".csv", ".txt")):
            metin = icerik.decode("utf-8-sig", errors="replace")
            df = pd.read_csv(io.StringIO(metin), sep=None, engine="python")  # ; veya , otomatik
        else:
            raise HTTPException(400, "Yalnızca CSV, Excel (.xlsx) veya SPSS (.sav) dosyası yükleyebilirsin")
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(400, f"Dosya okunamadı: {e}") from e
    df.columns = [str(c) for c in df.columns]
    df = df.astype(object).where(pd.notna(df), None)
    return {"satir_sayisi": len(df), "veri": {c: df[c].tolist() for c in df.columns}}
