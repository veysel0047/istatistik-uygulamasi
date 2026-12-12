# İstatistik Uygulaması — Premium Modüler Dönüşüm Planı

Durum: **Onay bekliyor.** Bu belge onaylanmadan hiçbir kod değişikliği yapılmayacak.
Hazırlanma: 11.12.2026 · Flutter 3.50.1 / Dart 3.14 · Sunucu: FastAPI (Render)

---

## Aşama 1 — Mevcut proje analizi ve envanter (tamamlandı)

### 1.1 Ekranlar

| Ekran | Dosya | Ne yapıyor |
|---|---|---|
| Verilerim (ana ekran) | `uygulama/lib/veri_ekrani.dart` | Sütun listesi, "Elle gir", "CSV / Excel", tümünü sil, tema düğmesi, sunucu adresi ayarı, "Analiz yap" düğmesi |
| Elle giriş | `uygulama/lib/elle_giris_ekrani.dart` | Tam ekran; sütun adı, tek tek / toplu giriş, düzenlenebilir değer çipleri, canlı özet (n, ortalama, min, maks), doğrulama mesajları |
| Analiz seç | `uygulama/lib/analiz_ekrani.dart` → `AnalizListesi` | Sunucudaki analiz listesini çeker, ikonla gösterir |
| Analiz formu | `uygulama/lib/analiz_ekrani.dart` → `AnalizFormu` | Sunucunun parametre tanımından (sutun, sutunlar, secim, sayi) formu kendiliğinden kurar |
| Sonuç | `uygulama/lib/sonuc_ekrani.dart` | Yorum kartı, tek değerler, tablolar (tanımlayıcı, ANOVA ortalamaları, regresyon katsayıları, çapraz tablo), histogram, saçılım + regresyon doğrusu, kutu grafiği (CustomPainter) |
| Sunucu adresi (iletişim kutusu) | `veri_ekrani.dart` → `_ayarlar` | Adresi kaydeder |
| Güncelleme (iletişim kutusu) | `uygulama/lib/guncelleme.dart` | GitHub "son" sürümüyle karşılaştırır, APK indirme bağlantısını açar |

Ortak: `main.dart` (tema: sistem/koyu/açık, `Tema` + `TemaDugmesi`), `api.dart` (HTTP istemcisi, 30 sn zaman aşımı, Türkçe hata mesajları).

### 1.2 İstatistiksel yöntemler (sunucu, `sunucu/app/analizler.py`)

| Grup | Yöntem | Kütüphane |
|---|---|---|
| Tanımlayıcı | n, ortalama, medyan, std. sapma, varyans, min, Q1, Q3, maks, çarpıklık, basıklık | numpy, scipy |
| Hipotez testleri | Shapiro-Wilk normallik · Tek örneklem t · Bağımsız iki örneklem t (Welch) · Eşleştirilmiş t · Tek yönlü ANOVA · Ki-kare bağımsızlık | scipy |
| İlişki | Pearson / Spearman korelasyon · Çoklu doğrusal regresyon (EKK) | scipy, statsmodels |
| Grafik verisi | Histogram · Kutu grafiği (1.5×IQR aykırı) · Saçılım + doğru | numpy |
| Veri | CSV (ayraç otomatik) ve Excel okuma, 10 MB sınırı | pandas, openpyxl |

Yardımcılar: `_sayisal`, `_cerceve` (eşleştirme, eksik satır atma, anlaşılır hata), `_f` (10 anlamlı basamak), `_yorum` (p ve α metni). Analizler `@analiz(...)` kayıt deseniyle tanımlı; uygulamadaki liste ve form sunucudan otomatik gelir.

### 1.3 Bağımlılıklar

Uygulama: `material_ui 1.11.1`, `http 1.6.0`, `file_picker 13.4.1`, `fl_chart 1.3.1`, `shared_preferences 2.5.6`, `url_launcher 6.3.3`, `cupertino_icons`. Hepsinin küçük güncellemesi var (uyumlu sürüm aralığında).
Sunucu: fastapi, uvicorn, pandas, numpy, scipy, statsmodels, openpyxl.

### 1.4 Testler ve altyapı

- Sunucu: `sunucu/tests/test_api.py` — 16 test (scipy ile karşılaştırma dahil).
- Uygulama: `widget_test.dart`, `sonuc_test.dart` — 6 test.
- GitHub Actions: `apk.yml` (APK derler, "son" sürümüne koyar), `testler.yml` (sunucu testleri).
- `flutter analyze`: 10 bilgi notu, hata yok.

### 1.5 İnceleme sırasında bulunan sorunlar

1. **Veriler buluta gidiyor.** Her analizde tüm veri Render sunucusuna gönderiliyor. "Kullanıcı verilerini izinsiz harici servislere gönderme" kuralıyla çelişiyor → Karar K1.
2. **Çevrimdışı çalışmıyor.** İnternet yoksa hiçbir analiz yapılamıyor; ücretsiz Render planı uyuyunca ilk istek ~1 dk sürüyor.
3. **Veriler kalıcı değil.** Uygulama kapanınca girilen tüm sütunlar siliniyor.
4. **α sabit 0.05.** Sunucu anlamlılık düzeyini parametre olarak almıyor; "varsayılan anlamlılık düzeyi" ayarı için gerekli.
5. **`package:flutter/material.dart` kullanımdan kalkıyor.** Flutter 3.47'den beri `package:material_ui/material_ui.dart` öneriliyor; analizdeki 10 notun kaynağı bu.
6. Regresyonun yorum metni yok; normallik yorumu α'yı göstermiyor.

---

## Onayını bekleyen kararlar

Her birinde önerim ilk sırada. "Onaylıyorum" dersen önerilenlerle ilerlerim.

**K1 — Hesaplamalar nerede yapılsın?**
- **(Önerilen) Hibrit:** Temel yöntemler (tanımlayıcı, t-testleri, ANOVA, ki-kare, korelasyon, regresyon, dağılımlar, hesaplayıcılar, simülasyon) telefonda saf Dart ile, internetsiz ve verinin dışarı çıkmadan hesaplanır. Ağır işler (makine öğrenmesi, SPSS dosyası okuma) sunucuda kalır ve gönderimden önce kullanıcıya açıkça sorulur. Dart sonuçları, sunucudaki scipy sonuçlarıyla aynı test verisinde karşılaştırılarak doğrulanır.
- Yalnız sunucu: daha az iş, ama çevrimdışı ve gizlilik kuralları karşılanmaz.

**K2 — Akıllı İstatistik Asistanı**
- **(Önerilen) Kurala dayalı yöntem seçici:** "Kaç grup var, veri türü ne, eşleştirilmiş mi, normal mi?" sorularıyla doğru testi önerir, uygulamanın içinde çalışır, dışarı veri göndermez.
- Yapay zekâ (LLM) sohbeti: API anahtarı, maliyet ve veri gizliliği kararı gerektirir; sonraya bırakılabilir.

**K3 — R ve Python Kod Laboratuvarı**
- **(Önerilen) Kod üretici:** Seçilen analiz ve sütunlar için çalışır R/Python/SPSS sözdizimini üretir, kopyalanır. Telefonda kod çalıştırılmaz.
- Sunucuda kod çalıştırma: herkese açık bir sunucuda rastgele kod çalıştırmak ciddi güvenlik riski; önermiyorum.

**K4 — Eğitim içeriği (Akademi, Kütüphane, yöntem sekmeleri)**
- **(Önerilen)** İçeriği ben JSON/Markdown dosyaları olarak yazarım; yöntem başına bir dosya. Formüller LaTeX. **Akademik kaynaklar senin tarafından doğrulanmalı** (kitap/makale künyeleri uydurma riskine karşı yalnız iyi bilinen ders kitaplarını yazarım ve her birini "doğrulanacak" diye işaretlerim).

**K5 — Dil:** **(Önerilen)** Önce yalnız Türkçe; yerelleştirme altyapısı (ARB dosyaları) kurulur, İngilizce sonra eklenir.

**K6 — Hazır olmayan modüller:** **(Önerilen)** Ana ekranda gösterilmez. Sahte veya "yakında" düğmesi olmaz. Her modül, çalışır hâle geldiği aşamada görünür olur.

---

## Hedef mimari (feature-first)

Mevcut yapı korunur, dosyalar yeni klasörlere taşınır. Durum yönetimi için yeni paket eklenmez: Flutter'ın kendi `ChangeNotifier` / `ValueNotifier` / `ListenableBuilder` yapıları kullanılır (mevcut `Tema` sınıfı zaten bu yöntemle çalışıyor).

```
uygulama/lib/
  main.dart                      uygulama girişi
  uygulama.dart                  MaterialApp, temalar, yönlendirme
  cekirdek/
    tasarim/                     tokenlar, renkler, tipografi, boşluk, hareket, tema
    bilesenler/                  ortak bileşenler (kart, bento ızgara, boş/hata durumu, iskelet, bölüm başlığı…)
    ayarlar/                     kalıcı kullanıcı tercihleri (AyarDeposu)
    depolama/                    veri setleri, geçmiş, yedek (JSON dosyaları)
    hesap/                       saf Dart istatistik motoru — arayüz kodu içermez
      dagilimlar.dart  tanimlayici.dart  testler.dart  iliski.dart  grafik_verisi.dart
    ag/api.dart                  sunucu istemcisi (mevcut api.dart)
  moduller/
    modul_kaydi.dart             12 modülün kimliği: ad, ikon, renk, ekran, hazır mı
    ana_sayfa/                   kontrol merkezi, arama, favoriler, son kullanılanlar
    analiz_merkezi/              mevcut analiz listesi + form + sonuç
    veri_merkezi/                mevcut veri ekranı + elle giriş + tablo düzenleyici
    grafik_studyosu/
    hesaplayicilar/
    dagilimlar/
    simulasyon/
    akademi/  kutuphane/  rapor/  asistan/  kod_lab/  makine_ogrenmesi/
    yontem_detay/                yöntem detay ekranı (sekmeli)
    ayarlar/                     kişiselleştirme merkezi
uygulama/assets/
  fontlar/                       paketle gelen yazı tipleri (çevrimdışı)
  icerik/yontemler/*.json        yöntem içerikleri
```

Büyük veri işlemleri `compute()` / `Isolate.run()` ile ayrı iş parçacığında yapılır; arayüz donmaz.

---

## Tasarım sistemi

**Renkler** (istediğin palet):
Primary `#5148CC` · Accent `#0D9488` · Koyu arka plan `#0C1220` · Açık arka plan `#F5F7FC` · Surface `#FFFFFF`. AMOLED temada arka plan `#000000`.

**Modül vurgu renkleri ve ikonları** (her renk, açık ve koyu temada 4.5:1 kontrast için Aşama 2'de ölçülüp gerekirse koyulaştırılacak):

| # | Modül | Renk | İkon (Material Symbols) | Durum |
|---|---|---|---|---|
| 1 | Analiz Merkezi | `#5148CC` | `analytics` | Var (yeniden tasarım) |
| 2 | İstatistik Akademisi | `#D97706` | `school` | Yeni |
| 3 | Veri Yönetim Merkezi | `#0D9488` | `table_view` | Kısmen var |
| 4 | Grafik Stüdyosu | `#C026D3` | `insert_chart` | Kısmen var (3 grafik) |
| 5 | İstatistiksel Hesaplayıcılar | `#2563EB` | `calculate` | Yeni |
| 6 | Makine Öğrenmesi | `#7C3AED` | `hub` | Yeni |
| 7 | Simülasyon Laboratuvarı | `#EA580C` | `casino` | Yeni |
| 8 | Olasılık Dağılımları | `#0891B2` | `area_chart` | Yeni |
| 9 | Akademik Rapor Merkezi | `#475569` | `description` | Yeni |
| 10 | Akıllı İstatistik Asistanı | `#16A34A` | `assistant` | Yeni |
| 11 | R ve Python Kod Laboratuvarı | `#E11D48` | `code` | Yeni |
| 12 | İstatistik Kütüphanesi | `#854D0E` | `local_library` | Yeni |

**Tokenlar** (`cekirdek/tasarim/`):
- Boşluk: 4'ün katları (4, 8, 12, 16, 24, 32, 48).
- Köşe yarıçapı: 8 / 12 / 20 / 28; bento kartlar 24.
- Tipografi: Material 3 ölçeği. Yazı tipi uygulamayla birlikte paketlenir (internetten indirilmez): arayüz için **Inter**, kod ve sayı tabloları için **JetBrains Mono** (ikisi de açık lisanslı). Sayılarda eşit genişlikli rakamlar kullanılır.
- Hareket: 150 / 250 / 400 ms; Material 3 "emphasized" eğrileri; ayarlardan kapatılabilir ve sistemdeki "animasyonları azalt" seçeneğine uyar.
- Yükseklik yerine ton farkı (Material 3 yüzey renkleri).

**Ortak bileşenler:** `ModulKarti`, `BentoIzgara`, `BolumBasligi`, `IstatistikDegeri` (etiket + büyük sayı), `SonucKarti`, `BosDurum`, `HataDurumu` (yeniden dene düğmesiyle), `Iskelet` (yükleniyor), `AramaCubugu`, `FavoriDugmesi`, `FormulGorunumu`, `KodBlogu`. Dokunsal geri bildirim Flutter'ın kendi `HapticFeedback` sınıfıyla verilir (yeni paket gerekmez).

---

## Ekran tasarımları

**Ana ekran (kontrol merkezi):** Üstte logo + başlık + evrensel arama (modüller, yöntemler, veri setleri). Altında bento ızgara: sabitlenen modüller (büyük kart), hızlı erişim (Veri ekle / Analiz yap / Son veri seti), favori araçlar, son kullanılan analizler. Uzun basınca kart sabitlenir/gizlenir; "Düzenle" modunda sürükleyerek sıralanır. Gereksiz bilgi yok; ayrıntı modülün içinde.

**Navigasyon:** Alt çubukta 5 sekme: Ana sayfa · Veri · Analiz · Öğren · Ayarlar. 600 dp'den geniş ekranlarda (tablet, yatay) alt çubuk yerine `NavigationRail`. Sayfa geçişleri Material 3 paylaşılan eksen / solma geçişleri.

**Her modülün ana ekranı:** Başlık bandı (modül rengi ve ikonu), arama, kategori çipleri (filtre), alt kategori listesi, favoriler.

**Yöntem detay ekranı** (her yöntem için, uygun sekmelerle): Genel bakış · Tanım ve amaç · Neden kullanılır · Varsayımlar · Formüller (LaTeX) · Hipotezler · Adım adım örnek · İnteraktif hesaplama · Örnek veri seti · Grafik · Yorumlama · APA 7 raporu · R kodu · Python kodu · SPSS adımları · Alıştırmalar · Kaynaklar. Kullanıcı modu (başlangıç / orta / ileri / akademik) hangi ayrıntıların gösterileceğini belirler.

---

## Aşamalar

Her aşamanın sonunda: `flutter analyze` temiz, tüm testler geçer, tarayıcıda/emülatörde ekran görüntüsüyle kontrol, ardından senin onayın ve commit.

### Aşama 2 — Tasarım sistemi ve ortak bileşenler ✅ (11.12.2026)
- **Yapılan:** `cekirdek/tasarim/tokenlar.dart` (renk, boşluk, yarıçap, süre), `cekirdek/tasarim/tema.dart` (açık / koyu / AMOLED / sistem, bileşen temaları, Inter), `cekirdek/bilesenler/durumlar.dart` (BosDurum, HataDurumu, Iskelet), `cekirdek/bilesenler/bolum_basligi.dart`; tüm dosyalar `material_ui`'ye geçti; paketler küçük sürümlerle güncellendi; `test/tasarim_test.dart` (kontrast ve kalıcılık dahil 8 test). `ModulKarti` ve `BentoIzgara` ilk kullanıldıkları Aşama 3'e kaldı.
- **Fark edilen:** "Tümünü sil" onay sormadan tüm veriyi siliyor → Aşama 4c'de geri alma eklenecek.
- **Dosyalar:** yeni `cekirdek/tasarim/*`, `cekirdek/bilesenler/*`, `assets/fontlar/*`; `pubspec.yaml` (fontlar); tüm `lib` ve `test` dosyalarında `material.dart` → `material_ui` geçişi; `main.dart` (yeni temalar: açık, koyu, AMOLED, sistem).
- **İşlemler:** tokenları ve temaları kur, bileşenleri yaz, mevcut ekranları yeni temaya bağla (görünüm değişir, işlev değişmez).
- **Riskler:** `material_ui` geçişinde API farkları; Material 3 Expressive bileşenlerinin bu sürümde hangilerinin hazır olduğu (yoksa kendi bileşenlerimizle karşılanır).
- **Test:** bileşen widget testleri (açık/koyu tema), kontrast ölçümü, mevcut 6 testin geçmesi.

### Aşama 3 — Ana ekran ve navigasyon ✅ (11.12.2026)
- **Yapılan:** `kabuk.dart` (alt çubuk / 600 dp üstünde yan ray, geri tuşu önce ana sayfaya), `moduller/ana_sayfa/*` (logo, arama, hızlı erişim, bento modüller, favoriler, son kullanılanlar, Düzenle: sırala/sabitle/gizle), `moduller/ayarlar/ayarlar_ekrani.dart` (tema, modüller, sunucu adresi, sürüm), `moduller/modul_kaydi.dart` (çalışan 3 modül: Analiz Merkezi, Veri Yönetimi, Grafik Stüdyosu), `cekirdek/ayarlar/tercihler.dart` (kalıcı), `cekirdek/depolama/veri_deposu.dart` (sekmeler arası ortak veri), `cekirdek/bilesenler/modul_karti.dart`. Analiz listesinde favori yıldızı; başarılı analizler "son kullanılanlar"a yazılır. `test/ana_sayfa_test.dart` (11 test; telefon/tablet, %200 yazı boyutu dahil).
- **Plandan fark:** "Öğren" sekmesi Akademi modülü hazır olunca eklenecek (sahte sekme yok); şimdilik 4 sekme.
- **Dosyalar:** `uygulama.dart`, `moduller/modul_kaydi.dart`, `moduller/ana_sayfa/*`, `cekirdek/ayarlar/ayar_deposu.dart`.
- **İşlemler:** kontrol merkezi, alt çubuk / NavigationRail, modül sabitleme-gizleme-sıralama (kalıcı), evrensel arama, son kullanılanlar.
- **Riskler:** mevcut "Verilerim" akışının bozulması → Veri sekmesi olarak aynen taşınır.
- **Test:** telefon (390×844) ve tablet (1024×768) boyutlarında widget testleri; sıralama ve sabitlemenin uygulama yeniden açılınca korunması.

### Aşama 4 — Mevcut modüllerin yeniden tasarımı + hesaplama katmanı ✅ (11.12.2026)
- **Yapılan 4d:** `moduller/grafik_studyosu/grafik_studyosu.dart` — her grafik kendi kartından kendi formuna ve sonuç ekranına açılır; liste katalogdaki "Grafikler" kategorisinden gelir (eski elle yazılan `grafikAnalizleri` kaldırıldı). Veri yokken "Veri ekle" yönlendirmesi. Grafik düzeltmeleri: boş araç ipucu kutusu yerine okunur ipucu (saçılımda (x, y), histogramda aralık + sayı), üst üste binen uç eksen etiketleri gizlendi, histogramda kesirli sayım etiketleri kaldırıldı, saçılımda kenar noktaları kırpılmasın diye %5 pay.
- **Yapılan 4a:** `cekirdek/hesap/dagilimlar.dart` (log-gama, tamamlanmamış beta/gama, normal, t, F, χ²) ve `cekirdek/hesap/analizler.dart` (12 analizin Dart karşılığı, sunucuyla aynı girdi/çıktı). `test/hesap/referans_uret.py` sunucunun kendi kodundan 44 durum + 34 dağılım değeri üretir; `test/hesap/hesap_test.dart` göreli 1e-8 toleransla karşılaştırır (hepsi geçiyor; bir sabit bozulunca testlerin kırıldığı da denendi). Shapiro-Wilk scipy 1.18'in Python uygulamasıyla aynı adımlarla yazıldı.
- **Yapılan 4b:** Analiz Merkezi artık sunucu istemez: kategoriler (Betimsel, Hipotez testleri, İlişki ve regresyon, Grafikler), liste içi arama, favoriler, hipotez testlerinde α seçimi (0.01 / 0.05 / 0.1). Form "Hesap bu cihazda yapılır" notunu gösterir.
- **Yapılan 4c:** veriler cihaza kaydedilir (`VeriDeposu`, SharedPreferences); sütun silme ve "Tümünü sil" için "Geri al"; CSV telefonda okunur (`cekirdek/depolama/csv_okuyucu.dart`: ayırıcı tespiti, tırnak, BOM, ondalık virgül). Excel hâlâ sunucuda okunur ama **göndermeden önce izin sorulur**.
- **Kaldırılan:** `Api.katalog/analizler/analiz` (kullanılmıyor). Sunucunun `/analiz` uç noktaları duruyor; gerekirse geri bağlanır.
- **Bilinen sınır:** regresyonda bağımsız değişkenler doğrusal bağımlıysa statsmodels sözde-ters ile sonuç verir, telefon anlaşılır hata verir. Veri SharedPreferences'ta (web'de ~5 MB sınırı).
- **4a Hesaplama motoru (K1 onaylanırsa):** `cekirdek/hesap/*` — mevcut 12 analizin saf Dart karşılığı (t, F, χ² dağılımları dahil). Analiz Merkezi önce telefonda hesaplar; sunucu yedek ve ağır işler için kalır.
- **4b Analiz Merkezi:** kategorili liste, arama, favoriler; form ve sonuç ekranı yeni bileşenlerle; α parametresi.
- **4c Veri Yönetim Merkezi:** mevcut veri ekranı + elle giriş yeni tasarımla; **veriler kalıcı olur** (veri setleri cihazda saklanır).
- **4d Grafik Stüdyosu (ilk hâli):** mevcut üç grafik ayrı ekranlarda.
- **Riskler:** Dart hesapları ile scipy arasında sayısal fark (özellikle küçük p değerlerinde dağılım fonksiyonlarının doğruluğu).
- **Test:** her yöntem için scipy'nin ürettiği referans değerlerle karşılaştırma testi (göreli hata < 1e-8); sunucu testleri değişmeden geçmeli.

### Aşama 5 — Detay ekranları ve kişiselleştirme
- **Dosyalar:** `moduller/yontem_detay/*`, `assets/icerik/yontemler/*.json`, `moduller/ayarlar/*`.
- **İşlemler:** mevcut 12 yöntem için detay ekranları ve içerikleri; LaTeX formül gösterimi; kişiselleştirme merkezi (tema, vurgu rengi, kart/liste görünümü, yazı boyutu, animasyonlar, kullanıcı modu, güven ve anlamlılık düzeyi, ondalık basamak, grafik ve rapor tercihleri, yedekle/geri yükle).
- **Yeni paket:** LaTeX için `flutter_math_fork` (önce Flutter 3.50 ile uyumu küçük bir denemeyle doğrulanır; uyumsuzsa formüller önceden SVG'ye çevrilip gösterilir).
- **Riskler:** içerik hacmi büyük; akademik kaynakların doğrulanması gerekir (K4).
- **Test:** içerik JSON şema testi (her yöntemde zorunlu sekmeler dolu mu), ayarların kalıcılık testi, yedek → geri yükle gidiş-dönüş testi.
- **Yapılan (11.12.2026):**
  - `cekirdek/ayarlar/ayarlar.dart`: vurgu rengi (6), yazı boyutu (sistemin üzerine çarpan), animasyonları azalt (sayfa geçişleri anında; sistem ayarıyla birleşir), ana sayfa kart/liste görünümü, kullanıcı modu, varsayılan α, ondalık basamak, histogram aralık sayısı, saçılımda regresyon doğrusu, varsayılana döndür.
  - `cekirdek/depolama/yedek.dart`: tüm kayıtlar tek JSON dosyasına; geri yüklemeden önce onay ve dosya doğrulaması (geçersiz dosya hiçbir şeye dokunmaz).
  - `moduller/yontem_detay/`: sekmeli yöntem sayfası (Genel · Formüller · Örnek · Yorum · Kod · Alıştırmalar · İleri). Mod: başlangıç → tanım, örnek, yorum, alıştırma; orta → + formül, hipotez, APA; ileri → + R/Python/SPSS kodu, ileri notlar; akademik → + kaynaklar. "Bu örnekle hesapla" örnek veriyi kullanıcının verisine dokunmadan hesaplar. Analiz formundaki kitap simgesinden açılır.
  - `assets/icerik/yontemler/*.json`: 12 yöntem. `test/icerik_test.dart` her dosyada zorunlu bölümleri, LaTeX'in çözümlendiğini ve içerikteki sayıların uygulamanın hesabıyla tuttuğunu denetler; `test/icerik/python_kod_kontrol.py` Python kodlarını çalıştırır.
- **Plandan fark:** 17 sekme yerine 7 sekmede toplandı (telefonda 17 sekme kullanılamaz); "Grafik" sekmesi yerine örnek hesap sonuç ekranında grafik gösterir. Rapor tercihleri Aşama 6'daki Rapor Merkezi'ne bırakıldı. JetBrains Mono paketlenmedi; kod sistem eş aralıklı yazı tipiyle gösterilir.
- **Doğrulanması gereken:** kaynak künyelerinin hepsi "doğrulanmadı" işaretli (K4). R ve SPSS kodları gözden geçirildi ama çalıştırılmadı.
- **İçerik yazılırken bulunan hesap eksikleri (hepsi Aşama 8'de giderildi):**
  - Sabit sütunla korelasyon, saçılım ve regresyonda açık hata yerine NaN/null ("p = nan") çıkıyor.
  - Welch t-testi serbestlik derecesini, ANOVA serbestlik derecelerini ve etki büyüklüğünü döndürmüyor (APA raporu yazmak için gerekli).
  - Regresyon α almıyor, yorum üretmiyor; katsayı güven aralığı yok.
  - Ki-karede beklenen frekans < 5 uyarısı yok; 2×2'de Yates otomatik.
  - Çarpıklık/basıklık düzeltilmemiş g1/g2 (SPSS G1/G2 verir); sonuç ekranı hangisi olduğunu söylemiyor.
  - Shapiro-Wilk n > 5000 için uyarı yok.

### Aşama 6 — Yeni modüller (her biri ayrı onayla, ayrı alt aşama)
Önerilen sıra (bağımlılık ve fayda sırasına göre):
1. **Olasılık Dağılımları** ✅ (11.12.2026) — normal, t, χ², F, binom, Poisson, üstel, düzgün: yoğunluk grafiği, olasılık ve kritik değer hesabı. (4a'daki motoru kullanır.)
   - `cekirdek/hesap/olasilik.dart`: yoğunluk, P(X ≤ x), P(X ≥ x), P(a ≤ X ≤ b), ters (kantil); kesiklide uçlar dahil. t'nin merkezinde ve üst kuyruklarda hassasiyet kaybı olmasın diye ayrı formüller.
   - `moduller/dagilimlar/`: dağılım seçimi, parametreler, 4 hesap türü (kritik değerde sol / sağ / iki yönlü), taralı grafik (kesiklide çubuk), ortalama/varyans. Girdi değiştikçe anında hesaplar.
   - Test: `test/hesap/olasilik_referans_uret.py` ile scipy'den 19 dağılım × yoğunluk/bdf/üst/ters/moment (göreli hata 1e-9, ters 1e-8); widget testleri.
2. **İstatistiksel Hesaplayıcılar** ✅ (11.12.2026) — örneklem büyüklüğü, güç analizi, güven aralığı, z/t/χ²/F tabloları, etki büyüklüğü (Cohen d, η², Cramér V).
   - `cekirdek/hesap/hesaplayicilar.dart`: ortalama için t aralığı, oran için Wilson aralığı, Cohen d / Hedges g, kısmi η², Cramér V; t-testi gücü merkezî olmayan t ile (Lenth AS 243) ve hedef güç için en küçük n.
   - `moduller/hesaplayicilar/`: 7 hesaplayıcı (girdi değiştikçe hesaplar, tam sayı alanında ondalığı reddeder), kritik değer tabloları (z, t, χ², F α = 0,05 / 0,01) cihazda üretilir.
   - Test: `test/hesap/hesaplayici_referans_uret.py` ile scipy + statsmodels referansı (güç 1e-8, n birebir); widget ve tablo testleri.
   - Kapsam dışı bırakılanlar: ANOVA / χ² / oran testleri için güç, eşit olmayan grup büyüklüğü.
3. **Veri Yönetimi (tamamı)** ✅ (11.12.2026) — tablo düzenleme, değişken türü, eksik veri, aykırı değer, filtre, sıralama, dönüştürme, analiz geçmişi, SPSS `.sav` aktarımı (sunucuda `pyreadstat`, kullanıcı onayıyla).
   - `cekirdek/veri/veri_islemleri.dart`: saf işlemler (girdiye dokunmaz, yeni veri döner): hizalama, eksik satır silme, ortalama/medyan/mod ile doldurma, Tukey aykırı değer (kutu grafiğiyle aynı çeyrekler), filtre, kararlı sıralama, ln/log/√/x²/1/x/z/merkezleme/sıra, iki sütun arası + − × ÷, sayısal ↔ kategorik.
   - Veri ekranı: "Sütunlar / Tablo" görünümü (hücre düzenleme, satır ekleme, basılı tutarak silme; 50 satırlık sayfalar), "Veri araçları" menüsü (her araç önce önizler, uygulayınca "Geri al"), "Analiz geçmişi" (son 30 sonuç, veri değişse de kaydedildiği gibi açılır; yedeğe dahil).
   - SPSS `.sav`: sunucuda `pyreadstat` (değer etiketleri uygulanır), gönderimden önce Excel'deki gibi izin sorulur.
   - Düzeltme: sütun düzenleme ekranı eksik değerleri atıp sütunu kısaltıyordu (satırlar kayıyordu); artık korunuyor. Dar ekranda iki taşma giderildi.
   - Test: `test/veri_islemleri_test.dart`, `test/veri_yonetimi_test.dart` (360 dp genişlikte), sunucuda SPSS testleri.
   - Kapsam dışı: veriyi dosyaya kaydetme (hâlâ SharedPreferences), değişken ölçek düzeyi (sıralı/nominal) etiketi, birden çok koşullu filtre.
4. **Grafik Stüdyosu (tamamı)** ✅ (11.12.2026) — başlık, renk, eksen, etiket, çizgi kalınlığı, gösterge, çıktı boyutu; yakınlaştırma/kaydırma/nokta inceleme; PNG dışa aktarma.
   - `cekirdek/grafik/grafik_cizimleri.dart`: histogram, kutu ve saçılım çizimleri sonuç ekranından buraya taşındı; `GrafikStili` (başlık, eksen adları, renk, çizgi kalınlığı, nokta boyutu, ızgara, gösterge, regresyon doğrusu) alır. Sonuç ekranı aynı çizimleri varsayılan stille kullanır. Kutu grafiğine sol eksen ve ızgara eklendi.
   - `moduller/grafik_studyosu/grafik_editoru.dart`: canlı önizlemeli düzenleyici (geniş ekranda yan yana, dar ekranda önizleme üstte sabit). Sütun seçimi, histogramda kutu sayısı, yakınlaştırma/kaydırma (histogramda yalnız yatay; fl_chart sınırı), dokununca değer (kutuda beş sayı özeti), "açık zemin" ile koyu temada da beyaz çıktı.
   - PNG: oran 4:3 / 16:9 / 1:1, genişlik 1200 / 1800 / 2400 px; önizlemede görünen hâli (yakınlaştırma dahil) kaydedilir.
   - Test: `test/grafik_editoru_test.dart` (PNG boyutu IHDR'den doğrulanır).
   - Kapsam dışı: elle eksen aralığı (yakınlaştırma karşılıyor), SVG/PDF çıktı, stilin kaydedilmesi.
5. **Simülasyon Laboratuvarı** ✅ (11.12.2026) — merkezî limit teoremi, örnekleme dağılımı, büyük sayılar yasası, güven aralığı kapsamı.
   - `cekirdek/hesap/simulasyon.dart`: parametreleri bilinen 5 kitle (normal, düzgün, üstel, iki tepeli, Bernoulli), Box–Muller, tohumlu `Random` (aynı tohum aynı sonuç), örnekleme dağılımı (ortalama / medyan / varyans), yürüyen ortalama, t güven aralıkları ve kapsama.
   - `moduller/simulasyon/`: 4 deney; her biri kısa açıklama, kitle ve n / tekrar / güven denetimleri, grafikler (kitle şekli, yoğunluk ölçekli histogram + MLT'de N(μ, σ/√n) eğrisi, üç yürüyen ortalama, 100 aralık), gözlenen ve teorik değerler, "Yeniden örnekle". Açıklama metinleri benim yazdığım; akademik doğrulama kullanıcıda (K4).
   - Test: `test/simulasyon_test.dart` (kitle momentleri, yoğunluk integrali, MLT'de σ/√n, varyansın yansızlığı, BSY, normalde ≈%95 kapsama, üstelde küçük n'de altında), `test/simulasyon_ekrani_test.dart` (360 dp).
   - Kapsam dışı: kullanıcının kendi verisinden yeniden örnekleme (bootstrap), animasyonlu adım adım örnekleme.
6. **İstatistik Akademisi + Kütüphane** ✅ (12.12.2026) — dersler, terimler sözlüğü, yöntem kartları.
   - `assets/icerik/akademi/dersler.json`: temelden ileriye 8 ders (veri türleri → test seçimi). Her derste bölümler, gerekirse LaTeX formül, 3 çoktan seçmeli soru (açıklamalı) ve ilgili yöntem sayfası, simülasyon deneyi ya da modül bağlantıları.
   - `assets/icerik/kutuphane/terimler.json`: 48 terim; Türkçe ve İngilizce adı, tanımı, gerekirse formülü, ilgili ders ve yöntem.
   - `moduller/akademi/`: ilerleme (tamamlanan dersler `Tercihler`'de kalıcı; yedeğe otomatik girer), ders sayfası, soru kartı (seçince doğru cevap ve açıklama, "Yeniden dene").
   - `moduller/kutuphane/`: Sözlük (Türkçe harf sırası; Türkçe ya da İngilizce arama; İ/ı duyarlı), Yöntemler (12 yöntem kategoriye göre, yöntem sayfasına açılır), Kaynakça (yöntem sayfalarındaki künyeler tekilleştirilir; yeni künye eklenmedi, hepsi "doğrulanmadı").
   - Alt çubukta 5. sekme "Öğren" (Aşama 3'te ertelenen) Akademi'yi açar. `FormulGorunumu` ortak bileşene taşındı.
   - Test: `test/akademi_test.dart` (içerik şeması, LaTeX, her bağlantının çözülmesi, Türkçe sıralama, kaynakça, 360 dp ders ve kütüphane akışı), ana sayfada Öğren sekmesi.
   - **Doğrulanması gereken (K4):** ders ve terim metinlerini ben yazdım.
   - Kapsam dışı: parametrik olmayan testler (derste "henüz yok" diye belirtildi), ders içi etkileşimli hesap, aralıklı tekrar.
7. **Akademik Rapor Merkezi** ✅ (12.12.2026) — analiz sonuçlarından APA 7 metin ve tablo; PDF dışa aktarma (yeni paket: `pdf`).
   - `cekirdek/rapor/apa.dart`: 12 analizin her biri için Türkçe APA 7 cümlesi (M, SS, n, sd, test istatistiği, p, etki büyüklüğü: d, dz, η², Cramér V, R²) ve gereken yerde tablo (betimsel, grup istatistikleri, çapraz tablo, regresyon katsayıları). APA sayı biçimi: ondalık virgül, 1'i aşamayan değerlerde baştaki sıfır yok, "p < ,001". Sonuç haritası sunucuyla aynı kaldığı için eksik değerler analiz anındaki veriden hesaplanır.
   - Rapor analiz çalışınca geçmiş kaydına anlık görüntü olarak yazılır (veri sonra değişse de rapor değişmez); eski kayıtlar listede yok, not gösterilir.
   - `moduller/rapor/`: geçmişten bölüm seçme, rapor başlığı, kâğıt görünümünde önizleme (tablolar sırayla numaralanır), "Metni kopyala" (tablolar sekmeyle), PDF (A4, 2,54 cm kenar, APA tablo çizgileri, sayfa numarası; Inter yazı tipi uygulamayla gelir). PDF yalnız kullanıcının seçtiği yere kaydedilir.
   - Test: `test/rapor/apa_test.dart` (12 analizin metni yöntem sayfalarındaki doğrulanmış APA örnekleriyle aynı istatistikleri verir, sayı biçimleri, tablo genişliği), `test/rapor/rapor_merkezi_test.dart` (geçmişte saklama, tablo numaraları, PDF üretimi ve yazı tipinin rapordaki her karakteri içermesi, 360 dp ekran, kopyalama, boş durum).
   - **Bilinen sınır:** Inter'in italik kesimi paketlenmediğinden PDF'te istatistik simgeleri ve tablo başlığı italik değil (önizlemede tablo başlığı italik). PDF kaydetme tarayıcıda denenmedi (indirme izni gerektirir); üretimi testte doğrulandı.
   - Kapsam dışı: Word (.docx) çıktısı, şekillerin rapora eklenmesi, kaynakça bölümü.
8. **Akıllı Asistan** (K2'ye göre) ve **Kod Laboratuvarı** (K3'e göre). ✅ (12.12.2026)
   - `cekirdek/asistan/yontem_secici.dart`: kurala dayalı karar ağacı (amaç → ölçek → grup sayısı → tasarım → normallik). Öneride neden, varsayımlar, varsayım sağlanmazsa alternatif, ilgili analiz, kod şablonu ve Akademi dersi. "Bilmiyorum" cevabı parametrik testi önerir ama önce normallik kontrolünü söyler; sıralama ölçeğinde parametrik olmayan test. Cihazda çalışır, veri göndermez.
   - Uygulamada olmayan yöntemler (Mann-Whitney, Wilcoxon, Kruskal-Wallis, frekans tablosu, lojistik regresyon) açıkça "henüz yok" diye belirtilir ve Kod Laboratuvarı'na yönlendirilir; "Analizi aç" düğmesi yalnız uygulamada olan analizde görünür. Tekrarlı ölçümler ANOVA / Friedman yalnız not olarak.
   - `cekirdek/kod/kod_uretici.dart`: 19 şablon için R, Python (pandas/scipy/statsmodels) ve SPSS sözdizimi; sütun adları dile göre tırnaklanır (boşluk, Türkçe harf, tırnak). SPSS'te bağımsız grup testleri için `VARSTOCASES` ile uzun biçim. `csvYaz`: kodların okuduğu `veri.csv`.
   - `moduller/kod_lab/`: şablon listesi, sütun seçimi (veri yoksa adlar elle), dil seçimi, kopyalama, "Veriyi veri.csv olarak kaydet" (yalnız kullanıcının seçtiği yere). Asistan önerisinden doğrudan koda geçilir.
   - Test: `test/asistan_test.dart` (bütün cevap yolları geçerli bir öneriyle biter ve her bağlantı çözülür, tipik senaryolar, 360 dp akış), `test/kod_lab_test.dart` (her şablon her dilde, CSV gidiş-dönüş, **üretilen 19 Python kodu sunucu ortamında çalıştırılır; 8 analizde istatistik uygulamanın sonucuyla aynı**, 360 dp ekran).
   - **Doğrulanmadı:** R ve SPSS kodları bu makinede çalıştırılamadı (R ve SPSS kurulu değil); sözdizimi yöntem sayfalarındaki örneklerle aynı kalıpta. Kurala dayalı öneriler ders kitabı kurallarıdır, araştırmacının yargısının yerini tutmaz.
   - Kapsam dışı: LLM sohbeti (K2), kod çalıştırma (K3), tekrarlı ölçümler ve Friedman şablonu.
9. **Makine Öğrenmesi** ✅ (12.12.2026) — lojistik regresyon, k-ortalamalar, karar ağacı, PCA.
   - **Karar değişikliği (12.12.2026, kullanıcı onayıyla):** planda sunucuda scikit-learn vardı; bunun yerine dört yöntem de telefonda saf Dart ile hesaplanır. Veri cihazdan çıkmaz, internetsiz çalışır, sunucuya yeni paket ve deploy gerekmez.
   - `cekirdek/hesap/makine_ogrenmesi.dart`: lojistik regresyon (Newton-Raphson; B, SH, z, p, odds oranı, model χ², McFadden R², karmaşıklık matrisi; tam ayrışmada anlaşılır hata), k-ortalamalar (k-means++ başlangıç, 10 deneme, sabit tohumla tekrarlanabilir; dirsek grafiği için k = 1…8), karar ağacı (CART, Gini, derinlik ve yaprak sınırı, değişken önemi), PCA (Jacobi özayrışımı, korelasyon ya da kovaryans matrisi, yükler, puanlar).
   - `moduller/makine_ogrenmesi/`: yöntem listesi ve dört ekran (sütun seçimi, parametreler, özet, tablolar, küme saçılımı, dirsek, yamaç grafiği, kurallar, değişken önemi). Renkler renk körlüğüne dayanıklı paletten.
   - Test: `test/ml/makine_ogrenmesi_test.dart` sonuçları statsmodels Logit (katsayı ve SH 1e-7), numpy özayrışımı, bağımsız Python CART (ağaç yapısı birebir) ve 300 başlangıçlı Lloyd (iç kareler) ile karşılaştırır (`test/ml/ml_referans.py`); `test/ml/ml_ekrani_test.dart` 360 dp ekranlar.
   - Bu aşamada 6h Kod Laboratuvarı'nda bir hata bulundu ve düzeltildi: çoklu sütun çiplerinde seçim hep siliniyordu (`..remove` önceliği). Regresyon testi eklendi.
   - **Bilinen sınırlar:** doğruluk modelin kurulduğu veride ölçülür (eğitim/test ayrımı ve çapraz doğrulama yok; ekranda yazıyor). Büyük veride hesaplar Aşama 7'de arka plana (isolate) taşındı. Kategorik bağımsız değişkenler (kukla kodlama) desteklenmiyor.
- **Test:** her modül için hesaplama testleri + widget testleri.

### Aşama 7 — Performans, erişilebilirlik, responsive
- 100 000 satırlık veride kaydırma ve hesaplama süresi; isolate kullanımı.
- Ekran okuyucu etiketleri (Semantics), 48 dp dokunma alanı, yazı boyutu %200'de taşma kontrolü, kontrast.
- Telefon, katlanabilir ve tablet boyutlarında ekran görüntüsü testleri.
- ✅ **Yapıldı:**
  - **Ölçüm (100 000 satır):** 12 temel analizin her biri 260 ms altında. Darboğazlar k-ortalamalar (6,2 sn) ve dirsek grafiği (46,9 sn) idi. Lloyd döngüsü tek geçişe indirildi; büyük veride deneme sayısı 3'e düşüyor; dirsek grafiği 5 000 satırlık sabit tohumlu örneklemle çiziliyor. Sonuç: k-ortalamalar ~2 sn, dirsek ~0,2 sn, karar ağacı ~0,8 sn. Sonuçlar referans testleriyle aynı kaldı.
  - **Arka plan:** `cekirdek/hesap/arka_plan.dart`. 20 000 satırı aşan veride analizler, makine öğrenmesi, büyük CSV okuma ve JSON kodlama `compute` ile ayrı isolate'te çalışıyor. Bu sırada düğmede "Hesaplanıyor…" görünüyor. Küçük veride doğrudan çalışıyor.
  - **Depolama:** 100 000 satır (~7 MB) web localStorage sınırını aşıyordu. Telefonda veri artık uygulama klasöründeki `veri.json` dosyasına yazılıyor; eski SharedPreferences kaydı ilk açılışta taşınıyor. Arka arkaya değişiklikler tek kayıtta birleşiyor. Kayıt başarısız olursa Veri ekranında uyarı çıkıyor. Yedekleme/geri yükleme veriyi depo üzerinden alıyor; eski yedek dosyalarıyla uyumlu. Yeni paket: `path_provider` (onaylı listede).
  - **Tablo kaydırma:** tablo zaten sayfalı (50 satır); 100 000 satırda sorun yok.
  - **Erişilebilirlik:** `test/erisilebilirlik/` 33 ekranı (5 sekme, bütün modüller, alt ekranlar, form ve sonuç ekranları) Flutter'ın 48 dp dokunma, etiketli dokunma hedefi ve metin kontrastı kurallarıyla sınıyor. Düzeltilenler: tema rengi seçicisi 44 → 48 dp, hesaplayıcı sonuç alanı 48 dp, elle girişteki mod düğmesi 48 dp, ekle düğmesine ekran okuyucu etiketi.
  - **Boyut ve yazı ölçeği:** aynı ekranlar telefon (360×800) yazı %200, katlanabilir (673×841) ve tablet yatay (1280×800) yazı %200'de açılıyor; taşma ya da hata testi düşürüyor. Düzeltilenler: bölüm başlığındaki sağ düğme sığmazsa alt satıra iniyor; dağılım hesap seçicisi taşmıyor; büyük yazıda mod düğmesinin simgeleri gizleniyor.
  - **Koyu tema:** aynı 33 ekran koyu ve AMOLED temada da kontrast kuralından geçiyor.
  - **Düğme kuralı (yeni test kuralı):** ekran okuyucunun "düğme" dediği her etkin öğenin dokunma eylemi olmalı. TalkBack denemesinde bulunan hata: ana sayfadaki modül kartları "düğme" diye okunuyor ama çift dokunuşla açılmıyordu (`excludeSemantics` InkWell'in eylemini siliyordu). Düzeltildi; kural eski kodda testi düşürüyor.
  - **Grafikler:** fl_chart çizimleri ekran okuyucuya hiçbir şey söylemiyordu. Histogram, saçılım, kutu, makine öğrenmesi (küme saçılımı, dirsek, açıklanan varyans) ve simülasyon grafikleri artık metin özeti veriyor (gözlem sayısı, aralık, en kalabalık sınıf, beş sayı özeti, regresyon doğrusu).
  - **Tablo:** hücreye dokunulup düzenlendiği için satır yüksekliği 40 → 48 dp. 100 000 satırda sayfa yazısı uzayınca alt satır 360 dp'de taşıyordu; sayfa düğmeleri gerekirse alt satıra iniyor. `test/performans/tablo_test.dart`: 100 000 satırda Veri sekmesi ve tablo açılışı, sayfa değişimi süre sınırıyla.
  - **Ekran görüntüsü testleri:** `test/ekran_goruntusu/` ana sayfa, veri, analiz, saçılım sonucu ve k-ortalamalar ekranlarını telefon (360×800), katlanabilir (673×841) ve tablette (1280×800) uygulamanın gerçek yazı tipiyle çizip `goldenler/` ile karşılaştırıyor (%0,5 piksel toleransı). Bu testler tablette saçılım grafiğinin x ekseni yazılarının üst üste bindiğini yakaladı; eksen adımı düzeltildi. Güncelleme: `flutter test test/ekran_goruntusu --update-goldens`.
  - **Cihazda (Android emülatörü, API 37):** `integration_test/cihaz_test.dart` gerçek dosya kaydını, yeniden yüklemeyi, yedek/geri yüklemeyi ve isolate hesaplarını sınıyor. 100 000 satır: kayıt 408 ms (4 MB), yükleme 146 ms, tanımlayıcı 132 ms, regresyon 140 ms, k-ortalamalar 1,5 sn (hata ayıklama derlemesi). Çalıştırma: `flutter test integration_test -d <cihaz>`. Yeni geliştirme bağımlılığı: `integration_test` (Flutter SDK'nın parçası).
  - **TalkBack:** emülatörde TalkBack açıkken erişilebilirlik ağacı incelendi: başlıklar, hızlı erişim düğmeleri, modül kartları ve alt sekmeler ("Tab 1 of 5") doğru okunuyor ve tıklanabilir.
  - **Bilinen sınırlar:** golden testleri Windows'ta üretildi; CI (Ubuntu) yazı tipi çizim farkı yüzünden onları atlıyor. Web'de `compute` ayrı iş parçacığı açmaz (tarayıcı sınırı); büyük veride web arayüzü hesap süresince donabilir, telefonda donmaz. TalkBack ile her ekran tek tek sesli gezilmedi; ağaç ana sayfada incelendi, diğer ekranlar otomatik kurallarla sınandı.

### Aşama 8 — İstatistiksel doğruluk kontrolü
- Tüm yöntemler için scipy/statsmodels referans değerleri üretilir, Dart sonuçları karşılaştırılır.
- Bilinen ders kitabı örnekleriyle elle doğrulama; sınır durumları (n=2, sabit sütun, eksik değer, çok küçük p).
- ✅ **Yapıldı (12.12.2026):**
  - **Referans karşılaştırması:** `test/hesap/referans_uret.py` sunucudaki scipy/statsmodels koduyla 69 durum üretir (önce 44). 12 analizin her sayısı göreli 1e-8 ile, her hata mesajı birebir karşılaştırılır.
  - **Eklenen sınır durumları:** n = 2 (t-testleri, tanımlayıcı), sabit sütun (t-testleri, ANOVA, korelasyon, regresyon, saçılım), doğrusal bağımlı bağımsız değişkenler, n = 5001 Shapiro-Wilk, çok küçük p (korelasyonda 3e-113, ANOVA'da 8e-79, ki-karede 1e-71; Spearman r = 1'de p = 0).
  - **Ders kitabı örnekleri** (`test/hesap/ders_kitabi_test.dart`, yayımlanmış R çıktılarıyla): Student uyku verisi (eşleştirilmiş ve Welch t), mtcars (korelasyon, lm katsayıları ve güven aralıkları, Shapiro-Wilk, SPSS çarpıklık/basıklık), PlantGrowth ANOVA, Agresti cinsiyet × parti ki-karesi. 7 testin hepsi tuttu.
  - **Giderilen eksikler** (Dart ve sunucuda birlikte):
    - Sabit sütunda "p = nan" yerine anlaşılır hata ("… sütunundaki değerlerin hepsi aynı; korelasyon hesaplanamaz").
    - Welch t-testi serbestlik derecesini ve Cohen d'yi (havuzlanmış SS) veriyor. Tek örneklemde Cohen d, eşleştirilmişte dz var.
    - ANOVA: sd (gruplar arası / içi) ve η².
    - Regresyon: α seçimi, katsayı güven aralıkları (sonuç tablosunda "%95 GA" sütunu), yorum.
    - Ki-kare: Yates düzeltmesinin uygulandığı yazıyor. En küçük beklenen frekans gösteriliyor. Cochran kuralı (gözelerin %20'sinden fazlasında beklenen < 5 ya da biri < 1) bozulunca uyarı kartı çıkıyor.
    - Çarpıklık ve basıklık artık SPSS/Excel'deki düzeltilmiş G1 / G2 (n < 3 / n < 4'te boş). Etiketler, içerik, R/Python kodu ve Kod Lab şablonu buna göre güncellendi.
    - Shapiro-Wilk n > 5000'de uyarı veriyor.
  - Sonuç ekranı uyarıları ayrı kartta gösteriyor. Regresyon ve ki-kare sonuç ekranları erişilebilirlik, boyut ve ekran görüntüsü testlerine eklendi.
  - **Bilinen sınırlar:** ders kitabı değerleri R belgelerinden ve Agresti'den alındı; künyeleri K4 gereği kullanıcı doğrulamalı. Ki-kare için Fisher kesin testi ve ANOVA için çoklu karşılaştırma (Tukey) yok; uyarı ve rapor metni bunları öneriyor.

### Aşama 9 — Son kontrol ve APK
- `flutter analyze` (sıfır uyarı), tüm testler, sunucu testleri, `flutter build apk --release`, GitHub Actions ile "son" sürümünün güncellenmesi.
- ✅ **Yerel kontrol (12.12.2026):**
  - `flutter analyze` temiz. 461 uygulama testi ve 18 sunucu testi geçti.
  - `flutter build apk --release` başarılı (65,8 MB).
  - Release APK emülatörde (API 37) açıldı ve sekmeler gezildi; çökme yok. Cihaz entegrasyon testi geçti (100 bin satır: kayıt 375 ms, yükleme 105 ms).
  - CI'da Python referans testleri `sunucu/.venv` olmadığı için atlanır, ekran görüntüsü testleri de yalnız Windows'ta çalışır. Geri kalan testler Linux'ta koşar.
- ✅ **Yayın (12.12.2026):** `tasarim-yenileme` kullanıcı onayıyla `main`'e birleştirildi ve push edildi. Push, "APK derle" iş akışını tetikler ve "son" sürümünü günceller. `sunucu/` değiştiği için Render sunucusu da yeniden kurulur.

---

## Eklenmesi düşünülen paketler

Her biri ilgili aşamada, Flutter 3.50.1 ile uyumu denenerek eklenir.

| Paket | Neden | Aşama |
|---|---|---|
| `path_provider` | veri setleri, geçmiş ve yedekleri cihazda saklamak | 4 |
| `flutter_math_fork` | LaTeX formül gösterimi | 5 |
| `flutter_localizations` + `intl` (Flutter SDK ile gelir) | Türkçe tarih/sayı biçimleri, dil altyapısı | 5 |
| `pdf` | rapor dışa aktarma | 6 |

Bilinçli olarak eklenmeyenler: durum yönetimi paketi, yönlendirme paketi, `google_fonts` (çevrimdışı çalışmaz), animasyon paketleri (Flutter'ın kendi araçları yeterli).

---

## Kapsam uyarısı

Bu dönüşüm büyük bir iş: 12 modül ve her yöntem için 17 sekmelik içerik. Aşama 2–5 mevcut uygulamayı premium hâle getirir. Aşama 6'daki her modül kendi başına ayrı bir iş paketidir. Her aşamanın sonunda çalışan, test edilmiş ve telefona kurulabilen bir sürüm olur; yarım kalmış özellik ana ekranda görünmez.
