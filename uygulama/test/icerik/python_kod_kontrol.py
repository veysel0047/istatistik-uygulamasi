"""Yöntem içeriklerindeki Python kodlarını çalıştırır; hata veren örnek kalmasın.

Sunucunun sanal ortamıyla (scipy, numpy, pandas, statsmodels) çalıştır:
    ..\\sunucu\\.venv\\Scripts\\python.exe test\\icerik\\python_kod_kontrol.py
"""
import json
import pathlib
import subprocess
import sys

klasor = pathlib.Path(__file__).resolve().parents[2] / "assets" / "icerik" / "yontemler"
hatali = 0
# Grafik kodları pencere açmasın; matplotlib kurulu değilse çizim çağrıları sahte nesneye gider.
ON_EK = (
    "import sys, unittest.mock as _m\n"
    "try:\n    import matplotlib; matplotlib.use('Agg')\n"
    "except ImportError:\n"
    "    sys.modules['matplotlib'] = _m.MagicMock(); sys.modules['matplotlib.pyplot'] = _m.MagicMock()\n"
)
for dosya in sorted(klasor.glob("*.json")):
    kod = json.loads(dosya.read_text(encoding="utf-8"))["kod"]["python"]
    sonuc = subprocess.run([sys.executable, "-c", ON_EK + kod], capture_output=True, text=True, timeout=120)
    durum = "tamam" if sonuc.returncode == 0 else "HATA"
    print(f"{dosya.stem:16} {durum}  {sonuc.stdout.strip()[:100]!r}")
    if sonuc.returncode:
        hatali += 1
        print(sonuc.stderr[-800:])
sys.exit(1 if hatali else 0)
