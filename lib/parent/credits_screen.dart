import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';

/// One piece of third-party work bundled in the app.
class Credit {
  const Credit({
    required this.work,
    required this.author,
    required this.licence,
    required this.source,
    required this.files,
  });

  factory Credit.fromJson(Map<String, dynamic> json) => Credit(
    work: json['work'] as String,
    author: json['author'] as String,
    licence: json['licence'] as String,
    source: json['source'] as String,
    files: [for (final f in json['files'] as List) f as String],
  );

  final String work;
  final String author;
  final String licence;
  final String source;

  /// Path prefixes of the bundled files this entry covers.
  final List<String> files;

  /// Whether [path] is one of this entry's files.
  bool covers(String path) => files.any(path.startsWith);

  static const String assetPath = 'assets/content/credits/credits.json';

  static List<Credit> parse(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    return [
      for (final e in json['entries'] as List)
        Credit.fromJson(e as Map<String, dynamic>),
    ];
  }

  static Future<List<Credit>> load({AssetBundle? bundle}) async =>
      parse(await (bundle ?? rootBundle).loadString(assetPath));
}

/// Parent-area page that thanks the people whose free work the app uses.
/// Links are plain text: nothing here opens a browser.
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key, this.bundle});

  final AssetBundle? bundle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.creditsTitle)),
      body: FutureBuilder<List<Credit>>(
        future: Credit.load(bundle: bundle),
        builder: (context, snapshot) {
          final credits = snapshot.data ?? const <Credit>[];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.creditsNote),
              const SizedBox(height: 8),
              for (final credit in credits)
                ListTile(
                  title: Text(credit.work),
                  subtitle: Text(
                    '${credit.author}\n${credit.licence}\n${credit.source}',
                    // Names and links read left to right in every language.
                    textDirection: TextDirection.ltr,
                  ),
                  isThreeLine: true,
                ),
            ],
          );
        },
      ),
    );
  }
}
