import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:istatistik_app/cekirdek/depolama/veri_deposu.dart';
import 'package:istatistik_app/cekirdek/tasarim/tema.dart';
import 'package:istatistik_app/kabuk.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ekranlar.dart';

/// Ekranı verilen boyut ve yazı ölçeğinde açar. Taşma ya da hata olursa test kendiliğinden düşer.
Future<void> ac(WidgetTester t, String ad, Widget Function() kur, {Size boyut = const Size(360, 800), double yazi = 1, ThemeData? tema}) async {
  SharedPreferences.setMockInitialValues({});
  VeriDeposu.klasor = () async => null;
  VeriDeposu.ornek.uygula(ornekVeri);
  t.view.physicalSize = boyut * 3;
  t.view.devicePixelRatio = 3;
  t.platformDispatcher.textScaleFactorTestValue = yazi;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  Kabuk.sekme.value = sekmesi(ad)?.index ?? 0;
  await t.pumpWidget(MaterialApp(theme: tema ?? Tema.acik, home: kur()));
  // Bazı ekranlarda sürekli animasyon var; pumpAndSettle yerine sabit süre.
  for (var i = 0; i < 20; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Ekran okuyucunun "düğme" dediği her etkin öğe çift dokunuşla çalışmalı.
/// (excludeSemantics içteki InkWell'in eylemini sessizce siliyordu.)
final dugmeDokunulur = _DugmeDokunulur();

class _DugmeDokunulur extends AccessibilityGuideline {
  @override
  String get description => 'Düğme olarak duyurulan öğelerin dokunma eylemi olmalı';

  @override
  FutureOr<Evaluation> evaluate(WidgetTester tester) {
    var sonuc = const Evaluation.pass();
    for (final view in tester.binding.renderViews) {
      void gez(SemanticsNode n) {
        final d = n.getSemanticsData();
        final dugme = d.flagsCollection.isButton;
        final pasif = d.flagsCollection.isEnabled == Tristate.isFalse;
        if (dugme && !pasif && !n.isMergedIntoParent && !d.hasAction(SemanticsAction.tap)) {
          sonuc += Evaluation.fail('$n: "${d.label}" düğme ama dokunma eylemi yok\n');
        }
        n.visitChildren((c) {
          gez(c);
          return true;
        });
      }

      final kok = view.owner?.semanticsOwner?.rootSemanticsNode;
      if (kok != null) gez(kok);
    }
    return sonuc;
  }
}

void main() {
  testWidgets('grafikler ekran okuyucuya metin özeti verir', (t) async {
    final h = t.ensureSemantics();
    await ac(t, 'sonuc:sacilim', ekranlar()['sonuc:sacilim']!);
    expect(find.bySemanticsLabel(RegExp(r'^Saçılım grafiği: 8 gözlem; x 160 ile 180')), findsOneWidget);
    h.dispose();
  });

  for (final MapEntry(key: ad, value: kur) in ekranlar().entries) {
    testWidgets('erişilebilirlik $ad: 48 dp dokunma, etiket, kontrast', (t) async {
      final h = t.ensureSemantics();
      await ac(t, ad, kur);
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(t, meetsGuideline(textContrastGuideline));
      await expectLater(t, meetsGuideline(dugmeDokunulur));
      h.dispose();
    });

    testWidgets('kontrast $ad: koyu ve AMOLED tema', (t) async {
      final h = t.ensureSemantics();
      for (final tema in [Tema.koyu, Tema.amoled]) {
        await ac(t, ad, kur, tema: tema);
        await expectLater(t, meetsGuideline(textContrastGuideline));
      }
      h.dispose();
    });

    for (final (cihaz, boyut, yazi) in [
      ('telefon, yazı %200', const Size(360, 800), 2.0),
      ('katlanabilir', const Size(673, 841), 1.0),
      ('tablet yatay, yazı %200', const Size(1280, 800), 2.0),
    ]) {
      testWidgets('boyut $ad: $cihaz', (t) => ac(t, ad, kur, boyut: boyut, yazi: yazi));
    }
  }
}
