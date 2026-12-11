import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

/// GitHub'daki "Son sürüm" ile bu APK'nın sürümünü karşılaştırır.
class Guncelleme {
  /// APK derlenirken `--dart-define=SURUM=<commit>` ile verilir.
  static const surum = String.fromEnvironment('SURUM');
  static const _api =
      'https://api.github.com/repos/veysel0047/istatistik-uygulamasi/releases/tags/son';
  static const apkAdresi =
      'https://github.com/veysel0047/istatistik-uygulamasi/releases/download/son/Istatistik.apk';

  /// Yeni sürüm varsa onun kısa kodunu döndürür, yoksa null.
  static Future<String?> yeniSurum() async {
    if (surum.isEmpty) return null; // bilgisayarda derlenen sürüm
    try {
      final r = await http.get(Uri.parse(_api)).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return null;
      final govde = (jsonDecode(r.body)['body'] ?? '') as String;
      final m = RegExp(r'Commit:\s*([0-9a-f]{7})').firstMatch(govde);
      final son = m?.group(1);
      return (son != null && son != surum) ? son : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> kontrolEt(BuildContext context) async {
    final yeni = await yeniSurum();
    if (yeni == null || !context.mounted) return;
    final indir = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.system_update),
        title: const Text('Yeni sürüm var'),
        content: const Text('Uygulamanın yeni sürümü hazır. İndirip kurmak ister misin?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Sonra')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('İndir')),
        ],
      ),
    );
    if (indir == true) {
      await launchUrl(Uri.parse(apkAdresi), mode: LaunchMode.externalApplication);
    }
  }
}
