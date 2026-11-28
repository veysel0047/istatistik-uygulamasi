# İstatistik Uygulaması

Telefonda veri girip (elle veya CSV/Excel) istatistik analizi yapan uygulama.

- `sunucu/` — Python (FastAPI) sunucusu; analizleri hesaplar.
- `uygulama/` — Flutter telefon uygulaması; veri girişi, analiz seçimi, sonuç ve grafikler.

## 1. Sunucuyu başlat (bilgisayarda)

```powershell
cd C:\Users\KOLUMAN\Desktop\istatistik-uygulamasi\sunucu
.\.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

Bu pencere açık kaldığı sürece sunucu çalışır. Denemek için tarayıcıda http://localhost:8000/docs adresini aç.

## 2. Uygulamayı telefona yükle

Telefon ve bilgisayar **aynı Wi-Fi ağında** olmalı.

1. APK dosyası: `uygulama\build\app\outputs\flutter-apk\app-debug.apk`
   Bu dosyayı telefona at (USB, Google Drive, WhatsApp...) ve aç. "Bilinmeyen kaynaklar" izni isterse ver.
2. Bilgisayarın IP adresini öğren:
   ```powershell
   (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -like '*Wi-Fi*' }).IPAddress
   ```
3. Uygulamada sağ üstteki ⚙️ simgesine bas, adresi `http://<IP>:8000` yap (ör. `http://192.168.1.20:8000`).
4. Windows Güvenlik Duvarı izin sorarsa **Özel ağlar** için izin ver.

## Kullanım

1. **Elle gir**: sütun adı yaz (ör. `boy`), değerleri `;` boşluk ya da alt satırla ayır. Ondalık için virgül veya nokta olur.
2. **CSV / Excel**: ilk satırı sütun adları olan dosya seç.
3. **Analiz yap** → analizi seç → sütunları seç → **Hesapla**.

## Mevcut analizler

Tanımlayıcı istatistik · Normallik (Shapiro-Wilk) · Tek örneklem / bağımsız / eşleştirilmiş t-testi · ANOVA · Ki-kare · Korelasyon (Pearson/Spearman) · Doğrusal regresyon · Histogram · Kutu grafiği · Saçılım grafiği

## Yeni analiz eklemek

`sunucu/app/analizler.py` dosyasına `@analiz(...)` ile işaretli bir fonksiyon eklemen yeterli. Uygulamadaki liste ve form kendiliğinden güncellenir; telefon tarafında kod değişikliği gerekmez.

## Nerede kaldık (23.11.2026)

- [x] Sunucu + 12 analiz, testleriyle
- [x] Flutter uygulaması: veri girişi, analiz seçimi, sonuç/grafik ekranları
- [x] Elle giriş ekranı modern tasarımla yenilendi
- [ ] Kullanıcı telefonda her şeyi kontrol edecek, hataları bildirecek
- [ ] Hataları düzelt
- [ ] Diğer ekranların arayüzünü kullanıcının istediği gibi yeniden tasarla
- [ ] Kullanıcının söyleyeceği yeni analizleri ekle

## Testler

```powershell
cd C:\Users\KOLUMAN\Desktop\istatistik-uygulamasi\sunucu; .\.venv\Scripts\python.exe -m pytest
```
```powershell
cd C:\Users\KOLUMAN\Desktop\istatistik-uygulamasi\uygulama; flutter test
```

## Bulut (bilgisayar kapalıyken)

- **Sunucu**: Render'da `render.yaml` ile çalışır → `https://istatistik-sunucu.onrender.com` (ücretsiz planda 15 dk boşta kalınca uyur, ilk istek ~1 dk sürebilir).
- **APK**: `main`e her `uygulama/` değişikliğinde GitHub Actions derler. Uygulama açılışta yeni sürümü kendisi sorar; elle indirmek için: https://github.com/veysel0047/istatistik-uygulamasi/releases/download/son/Istatistik.apk
- Sunucu adresi farklıysa GitHub → Settings → Variables → `SUNUCU_ADRESI` değişkenini ayarla.
- Görev vermek: telefonda Claude uygulaması → Code → bu depo.
