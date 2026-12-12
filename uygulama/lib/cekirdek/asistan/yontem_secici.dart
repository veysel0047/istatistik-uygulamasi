/// Akıllı İstatistik Asistanı (plan K2): kurala dayalı yöntem seçici. Cihazda çalışır, veri göndermez.
/// Cevaplar bir haritada birikir; [sonrakiAdim] ya bir sonraki soruyu ya da öneriyi döndürür.
library;

typedef Secenek = ({String deger, String etiket, String? aciklama});

class AsistanSorusu {
  final String kimlik, soru;
  final String? ipucu;
  final List<Secenek> secenekler;
  const AsistanSorusu(this.kimlik, this.soru, this.secenekler, {this.ipucu});
}

class Oneri {
  final String baslik;

  /// Uygulamadaki analizin katalog adı; uygulamada yoksa null.
  final String? analiz;

  /// Kod Laboratuvarı şablonu.
  final String? kod;

  /// İlgili Akademi dersi.
  final String? ders;
  final List<String> neden, varsayimlar;
  final String? alternatif, not;
  const Oneri({
    required this.baslik,
    required this.neden,
    this.analiz,
    this.kod,
    this.ders,
    this.varsayimlar = const [],
    this.alternatif,
    this.not,
  });
}

/// Ya soru ya öneri.
typedef Adim = ({AsistanSorusu? soru, Oneri? oneri});

const _amac = AsistanSorusu('amac', 'Ne yapmak istiyorsun?', [
  (deger: 'betimle', etiket: 'Veriyi özetlemek', aciklama: 'Ortalama, yayılım, frekans'),
  (deger: 'karsilastir', etiket: 'Grupları ya da ölçümleri karşılaştırmak', aciklama: 'Fark var mı?'),
  (deger: 'iliski', etiket: 'İki değişken arasındaki ilişkiyi incelemek', aciklama: 'Birlikte değişiyorlar mı?'),
  (deger: 'tahmin', etiket: 'Bir değişkeni diğerlerinden tahmin etmek', aciklama: 'Model kurmak'),
  (deger: 'normallik', etiket: 'Verinin normal dağılıp dağılmadığını görmek', aciklama: null),
]);

const _betimOlcek = AsistanSorusu('olcek', 'Özetleyeceğin değişken ne tür?', [
  (deger: 'sayisal', etiket: 'Sayısal', aciklama: 'Boy, puan, gelir…'),
  (deger: 'kategorik', etiket: 'Kategorik', aciklama: 'Cinsiyet, şehir, evet/hayır…'),
]);

const _bagimliOlcek = AsistanSorusu('olcek', 'Karşılaştıracağın ölçüm (bağımlı değişken) ne tür?', [
  (deger: 'sayisal', etiket: 'Sayısal (aralık/oran)', aciklama: 'Puan, süre, ağırlık…'),
  (deger: 'siralama', etiket: 'Sıralama (ordinal)', aciklama: 'Likert maddesi, derece…'),
  (deger: 'kategorik', etiket: 'Kategorik', aciklama: 'Evet/hayır, tercih edilen seçenek…'),
], ipucu: 'Ölçek düzeylerini Akademi\'deki "Veri ve değişken türleri" dersinde bulabilirsin.');

const _grup = AsistanSorusu('grup', 'Kaç grup ya da ölçüm karşılaştırılacak?', [
  (deger: 'tek', etiket: 'Tek grup, bilinen bir değerle', aciklama: 'Ör. sınıf ortalaması 70\'ten farklı mı?'),
  (deger: 'iki', etiket: 'İki grup ya da iki ölçüm', aciklama: null),
  (deger: 'cok', etiket: 'Üç ya da daha çok grup', aciklama: null),
]);

const _tasarim = AsistanSorusu('tasarim', 'Gruplar nasıl oluştu?', [
  (deger: 'bagimsiz', etiket: 'Farklı kişiler', aciklama: 'Ör. kadınlar ve erkekler, deney ve kontrol'),
  (deger: 'eslestirilmis', etiket: 'Aynı kişiler tekrar ölçüldü', aciklama: 'Ör. ön test – son test'),
]);

AsistanSorusu _normal(String neyin) => AsistanSorusu('normal', '$neyin yaklaşık normal dağılıyor mu?', [
      (deger: 'evet', etiket: 'Evet', aciklama: 'Histogram çan biçimli ya da Shapiro-Wilk p > ,05'),
      (deger: 'hayir', etiket: 'Hayır', aciklama: 'Belirgin çarpıklık ya da aykırı değerler var'),
      (deger: 'bilmiyorum', etiket: 'Bilmiyorum', aciklama: null),
    ], ipucu: 'Her grupta 30\'dan çok gözlem varsa ortalamaya dayalı testler normallikten sapmaya dayanıklıdır.');

const _iliskiTur = AsistanSorusu('turler', 'İki değişken ne tür?', [
  (deger: 'ikiSayisal', etiket: 'İkisi de sayısal', aciklama: 'Ör. çalışma süresi ve puan'),
  (deger: 'ikiKategorik', etiket: 'İkisi de kategorik', aciklama: 'Ör. cinsiyet ve tercih'),
  (deger: 'karma', etiket: 'Biri kategorik, biri sayısal', aciklama: 'Ör. cinsiyet ve puan'),
]);

const _iliskiBicim = AsistanSorusu('normal', 'İlişki ve değişkenler nasıl?', [
  (deger: 'evet', etiket: 'Doğrusal, iki değişken de yaklaşık normal', aciklama: 'Saçılım grafiği düz bir bant gibi'),
  (deger: 'hayir', etiket: 'Doğrusal değil, aykırı değer var ya da sıralama ölçeği', aciklama: 'Ama tek yönlü (hep artan ya da azalan)'),
  (deger: 'bilmiyorum', etiket: 'Bilmiyorum', aciklama: null),
]);

const _tahminSonuc = AsistanSorusu('sonuc', 'Tahmin edeceğin değişken ne tür?', [
  (deger: 'sayisal', etiket: 'Sayısal', aciklama: 'Ör. sınav puanı'),
  (deger: 'ikili', etiket: 'İki kategorili', aciklama: 'Ör. geçti/kaldı'),
]);

const _bilmiyorumNotu = 'Önce Normallik testiyle (ya da histogramla) kontrol et. Normal değilse ve gruplar küçükse alternatife geç.';

Adim _s(AsistanSorusu s) => (soru: s, oneri: null);
Adim _o(Oneri o) => (soru: null, oneri: o);

/// Cevaplara göre bir sonraki adım. Bilinmeyen bir cevap gelirse ilgili soru yeniden sorulur.
Adim sonrakiAdim(Map<String, String> c) {
  switch (c['amac']) {
    case null:
      return _s(_amac);
    case 'normallik':
      return _o(const Oneri(
        baslik: 'Normallik testi (Shapiro-Wilk)',
        analiz: 'normallik',
        kod: 'normallik',
        ders: 'normal_dagilim',
        neden: ['Shapiro-Wilk, küçük ve orta örneklemlerde normallikten sapmayı en iyi yakalayan testlerdendir.'],
        not: 'Sonucu mutlaka histogramla birlikte yorumla: büyük örneklemde önemsiz sapmalar da anlamlı çıkar.',
      ));
    case 'betimle':
      return switch (c['olcek']) {
        'sayisal' => _o(const Oneri(
            baslik: 'Tanımlayıcı istatistik',
            analiz: 'tanimlayici',
            kod: 'tanimlayici',
            ders: 'merkezi_egilim',
            neden: [
              'Sayısal bir değişkeni ortalama, medyan, standart sapma ve çeyreklerle özetler.',
              'Dağılımın şekli için histogram, aykırı değerler için kutu grafiği ekle.',
            ],
            not: 'Dağılım çarpıksa tipik değer olarak medyanı raporla.',
          )),
        'kategorik' => _o(const Oneri(
            baslik: 'Frekans ve yüzde tablosu',
            kod: 'frekans',
            ders: 'veri_turleri',
            neden: ['Kategorik değişkenlerde ortalama anlamsızdır; her kategorinin sayısı ve yüzdesi verilir.'],
            not: 'Uygulamada ayrı bir frekans analizi henüz yok; Kod Laboratuvarı\'ndan R ya da Python kodunu alabilirsin.',
          )),
        _ => _s(_betimOlcek),
      };
    case 'tahmin':
      return switch (c['sonuc']) {
        'sayisal' => _o(const Oneri(
            baslik: 'Doğrusal regresyon',
            analiz: 'regresyon',
            kod: 'regresyon',
            ders: 'test_secimi',
            neden: ['Sayısal bir sonucu bir ya da daha çok değişkenden tahmin eder; her değişkenin katkısını ve R²\'yi verir.'],
            varsayimlar: [
              'İlişki doğrusaldır.',
              'Artıklar bağımsızdır, yaklaşık normal dağılır ve varyansları sabittir.',
              'Bağımsız değişkenler birbirleriyle çok yüksek ilişkili değildir.',
            ],
          )),
        'ikili' => _o(const Oneri(
            baslik: 'Lojistik regresyon',
            kod: 'lojistik',
            neden: ['Sonuç iki kategorili olduğunda doğrusal regresyon yerine olasılığı modelleyen lojistik regresyon kullanılır.'],
            varsayimlar: ['Gözlemler bağımsızdır.', 'Bağımsız değişkenlerle sonucun log-odds\'u arasında doğrusal ilişki vardır.'],
            not: 'Uygulamada henüz yok; Kod Laboratuvarı\'ndan R ya da Python kodunu alabilirsin.',
          )),
        _ => _s(_tahminSonuc),
      };
    case 'iliski':
      switch (c['turler']) {
        case null:
          return _s(_iliskiTur);
        case 'ikiKategorik':
          return _o(_kiKare);
        case 'karma':
          // Kategorik değişken grupları tanımlar: bu aslında bir karşılaştırmadır.
          return _karsilastir({...c, 'olcek': 'sayisal'}, karmaNotu: true);
        case 'ikiSayisal':
          return switch (c['normal']) {
            'evet' || 'bilmiyorum' => _o(Oneri(
                baslik: 'Pearson korelasyonu',
                analiz: 'korelasyon',
                kod: 'pearson',
                ders: 'test_secimi',
                neden: [
                  if (c['normal'] == 'bilmiyorum') 'Önce saçılım grafiğine bak: noktalar düz bir bant oluşturuyorsa Pearson uygundur.',
                  'İki sayısal değişken arasındaki doğrusal ilişkinin yönünü ve gücünü (r) verir.',
                ],
                varsayimlar: const ['İlişki doğrusaldır.', 'İki değişken de yaklaşık normal dağılır.', 'Belirgin aykırı değer yoktur.'],
                alternatif: 'Varsayımlar sağlanmazsa Spearman sıra korelasyonu (Korelasyon analizinde "spearman" seç).',
              )),
            'hayir' => _o(const Oneri(
                baslik: 'Spearman sıra korelasyonu',
                analiz: 'korelasyon',
                kod: 'spearman',
                ders: 'test_secimi',
                neden: [
                  'Değerlerin kendisi yerine sıralarını kullanır; aykırı değerlerden az etkilenir.',
                  'Doğrusal olmasa da tek yönlü (monoton) ilişkiyi ölçer.',
                ],
                not: 'Korelasyon analizini açınca Yöntem olarak "spearman" seç.',
              )),
            _ => _s(_iliskiBicim),
          };
      }
      return _s(_iliskiTur);
    case 'karsilastir':
      return _karsilastir(c);
  }
  return _s(_amac);
}

const _kiKare = Oneri(
  baslik: 'Ki-kare bağımsızlık testi',
  analiz: 'ki_kare',
  kod: 'ki_kare',
  ders: 'test_secimi',
  neden: ['İki kategorik değişkenin çapraz tablosunda gözlenen ve beklenen frekansları karşılaştırır.'],
  varsayimlar: ['Gözlemler bağımsızdır; her kişi tabloda yalnız bir hücrededir.', 'Beklenen frekansların çoğu en az 5\'tir.'],
  alternatif: 'Beklenen frekanslar küçükse (2×2 tabloda) Fisher\'ın kesin testi.',
);

Adim _karsilastir(Map<String, String> c, {bool karmaNotu = false}) {
  final olcek = c['olcek'];
  if (olcek == null) return _s(_bagimliOlcek);
  if (olcek == 'kategorik') return _o(_kiKare);
  final grup = c['grup'];
  if (grup == null) return _s(_grup);
  final tasarim = c['tasarim'];
  if (grup != 'tek' && tasarim == null) return _s(_tasarim);
  final siralama = olcek == 'siralama';
  final normal = siralama ? 'hayir' : c['normal'];
  if (normal == null) {
    return _s(_normal(switch ((grup, tasarim)) {
      ('tek', _) => 'Ölçüm',
      (_, 'eslestirilmis') => 'İki ölçüm arasındaki farklar',
      _ => 'Her gruptaki ölçümler',
    }));
  }
  final parametrik = normal != 'hayir';
  final onNot = [
    if (karmaNotu) 'Kategorik değişken grupları, sayısal değişken ölçümü tanımlıyor: bu bir grup karşılaştırmasıdır.',
    if (siralama) 'Sıralama ölçeğinde ortalama yerine sıralar karşılaştırılır; parametrik olmayan test uygundur.',
    if (normal == 'bilmiyorum') _bilmiyorumNotu,
  ];
  const yok = 'Uygulamada henüz yok; Kod Laboratuvarı\'ndan R, Python ya da SPSS kodunu alabilirsin.';

  switch ((grup, tasarim)) {
    case ('tek', _):
      return _o(parametrik
          ? Oneri(
              baslik: 'Tek örneklem t testi',
              analiz: 't_tek',
              kod: 't_tek',
              ders: 'hipotez_testi',
              neden: [...onNot, 'Bir grubun ortalamasını bilinen ya da iddia edilen bir değerle karşılaştırır.'],
              varsayimlar: const ['Gözlemler bağımsızdır.', 'Ölçüm yaklaşık normal dağılır (n ≥ 30 ise dayanıklıdır).'],
              alternatif: 'Normal değilse tek örneklem Wilcoxon işaretli sıralar testi.',
            )
          : Oneri(
              baslik: 'Tek örneklem Wilcoxon işaretli sıralar testi',
              kod: 'wilcoxon_tek',
              ders: 'test_secimi',
              neden: [...onNot, 'Medyanın bilinen bir değerden farklı olup olmadığını, normallik varsaymadan sınar.'],
              varsayimlar: const ['Gözlemler bağımsızdır.', 'Değerler karşılaştırma değeri çevresinde yaklaşık simetriktir.'],
              not: yok,
            ));
    case ('iki', 'bagimsiz'):
      return _o(parametrik
          ? Oneri(
              baslik: 'Bağımsız iki örneklem t testi (Welch)',
              analiz: 't_bagimsiz',
              kod: 't_bagimsiz',
              ders: 'test_secimi',
              neden: [...onNot, 'İki farklı grubun ortalamalarını karşılaştırır; Welch düzeltmesi varyansların eşit olmasını gerektirmez.'],
              varsayimlar: const ['Gruplar ve gözlemler bağımsızdır.', 'Her grupta ölçüm yaklaşık normal dağılır.'],
              alternatif: 'Normal değilse ve gruplar küçükse Mann-Whitney U testi.',
            )
          : Oneri(
              baslik: 'Mann-Whitney U testi',
              kod: 'mann_whitney',
              ders: 'test_secimi',
              neden: [...onNot, 'İki bağımsız grubun dağılımlarını (sıralarını) normallik varsaymadan karşılaştırır.'],
              varsayimlar: const ['Gruplar ve gözlemler bağımsızdır.', 'Ölçüm en az sıralama ölçeğindedir.'],
              not: yok,
            ));
    case ('iki', _):
      return _o(parametrik
          ? Oneri(
              baslik: 'Eşleştirilmiş t testi',
              analiz: 't_eslestirilmis',
              kod: 't_eslestirilmis',
              ders: 'test_secimi',
              neden: [...onNot, 'Aynı kişilerin iki ölçümü arasındaki ortalama farkı sınar; kişiler arası farkları ayıklar.'],
              varsayimlar: const ['Çiftler birbirinden bağımsızdır.', 'Farklar yaklaşık normal dağılır.'],
              alternatif: 'Farklar normal değilse Wilcoxon işaretli sıralar testi.',
            )
          : Oneri(
              baslik: 'Wilcoxon işaretli sıralar testi',
              kod: 'wilcoxon',
              ders: 'test_secimi',
              neden: [...onNot, 'Eşleştirilmiş ölçümleri, farkların sıralarıyla ve normallik varsaymadan karşılaştırır.'],
              varsayimlar: const ['Çiftler birbirinden bağımsızdır.', 'Farklar yaklaşık simetrik dağılır.'],
              not: yok,
            ));
    case ('cok', 'bagimsiz'):
      return _o(parametrik
          ? Oneri(
              baslik: 'Tek yönlü ANOVA',
              analiz: 'anova',
              kod: 'anova',
              ders: 'test_secimi',
              neden: [
                ...onNot,
                'Üç ya da daha çok grubun ortalamasını tek testte karşılaştırır; ayrı ayrı t testleri Tip I hatayı şişirir.',
              ],
              varsayimlar: const [
                'Gruplar ve gözlemler bağımsızdır.',
                'Her grupta ölçüm yaklaşık normal dağılır.',
                'Grup varyansları birbirine yakındır.',
              ],
              alternatif: 'Normal değilse Kruskal-Wallis testi.',
              not: 'Anlamlı sonuç çıkarsa hangi grupların farklı olduğunu çoklu karşılaştırma testi (ör. Tukey) gösterir.',
            )
          : Oneri(
              baslik: 'Kruskal-Wallis testi',
              kod: 'kruskal_wallis',
              ders: 'test_secimi',
              neden: [...onNot, 'Üç ya da daha çok bağımsız grubu sıralarla, normallik varsaymadan karşılaştırır.'],
              varsayimlar: const ['Gruplar ve gözlemler bağımsızdır.', 'Ölçüm en az sıralama ölçeğindedir.'],
              not: yok,
            ));
    default: // ('cok', 'eslestirilmis')
      return _o(Oneri(
        baslik: parametrik ? 'Tekrarlı ölçümler ANOVA' : 'Friedman testi',
        neden: [
          ...onNot,
          parametrik
              ? 'Aynı kişilerin üç ya da daha çok ölçümünü karşılaştırır.'
              : 'Aynı kişilerin üç ya da daha çok ölçümünü sıralarla, normallik varsaymadan karşılaştırır.',
        ],
        varsayimlar: parametrik ? const ['Küresellik (farkların varyanslarının eşitliği) varsayımı Mauchly testiyle sınanır.'] : const [],
        not: 'Uygulamada ve Kod Laboratuvarı\'nda henüz yok; R\'de rstatix::anova_test ya da friedman.test kullanılabilir.',
      ));
  }
}
