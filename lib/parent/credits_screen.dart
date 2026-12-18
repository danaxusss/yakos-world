import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';

/// One third-party work we ship, with what its licence asks us to show.
class CreditEntry {
  const CreditEntry({
    required this.work,
    required this.author,
    required this.licence,
    required this.source,
    required this.files,
    this.changes,
  });

  factory CreditEntry.fromJson(Map<String, dynamic> json) {
    String need(String key) {
      final value = json[key];
      if (value is! String || value.isEmpty) {
        throw FormatException('A credit needs "$key".');
      }
      return value;
    }

    final files = [for (final f in (json['files'] as List? ?? const [])) '$f'];
    if (files.isEmpty) throw const FormatException('A credit needs files.');
    final licence = need('licence');
    if (!allowedLicences.contains(licence)) {
      throw FormatException('Licence "$licence" is not allowed.');
    }
    return CreditEntry(
      work: need('work'),
      author: need('author'),
      licence: licence,
      source: need('source'),
      files: files,
      changes: json['changes'] as String?,
    );
  }

  /// Licences that can ship next to our CC BY-SA 4.0 content. No NC, no ND.
  static const Set<String> allowedLicences = {
    'Public domain',
    'CC0 1.0',
    'CC BY 3.0',
    'CC BY 4.0',
    'CC BY-SA 3.0',
    'CC BY-SA 4.0',
  };

  final String work;
  final String author;
  final String licence;
  final String source;
  final List<String> files;
  final String? changes;
}

class Credits {
  static const String assetPath = 'assets/content/credits/audio.json';

  static List<CreditEntry> parse(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    return [
      for (final item in json['credits'] as List)
        CreditEntry.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  static Future<List<CreditEntry>> load({AssetBundle? bundle}) async =>
      parse(await (bundle ?? rootBundle).loadString(assetPath));
}

/// Parent area: authors and licences of the songs and music we use.
/// Sources are plain text, never links, so nothing here leaves the app.
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.creditsTitle)),
      body: FutureBuilder<List<CreditEntry>>(
        future: Credits.load(),
        builder: (context, snapshot) {
          final credits = snapshot.data;
          if (credits == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.creditsNote),
              const SizedBox(height: 12),
              for (final c in credits)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${c.work} · ${c.author}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(l10n.creditsLicence(c.licence)),
                        // Isolate the web address so it reads left to right
                        // inside Arabic text.
                        SelectableText(
                          l10n.creditsSource('\u2066${c.source}\u2069'),
                        ),
                        if (c.changes != null)
                          Text(l10n.creditsChanges(c.changes!)),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
