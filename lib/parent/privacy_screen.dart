import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';

/// Kinds of block in the privacy policy's simple Markdown.
enum PolicyBlockKind { title, heading, bullet, paragraph }

/// One block of the privacy policy. [spans] alternate plain and bold text:
/// even indexes are plain, odd indexes are bold (from `**…**`).
class PolicyBlock {
  const PolicyBlock(this.kind, this.spans);

  final PolicyBlockKind kind;
  final List<String> spans;

  String get text => spans.join();
}

/// The privacy policy bundled from `docs/privacy/<lang>.md`, so a parent can
/// read it offline. It is the same file that the store pages link to.
class PrivacyPolicy {
  static const List<String> languages = ['en', 'ar', 'fr'];

  static String assetPath(String languageCode) =>
      'docs/privacy/${languages.contains(languageCode) ? languageCode : 'en'}.md';

  /// Parses the small Markdown subset the policy uses: `#` and `##`
  /// headings, `- ` bullets, paragraphs, `**bold**` and `_italic_` lines.
  /// HTML tags (the Arabic file's `<div dir="rtl">`) are dropped.
  static List<PolicyBlock> parse(String text) {
    final blocks = <PolicyBlock>[];
    for (final raw in text.split('\n')) {
      var line = raw.trim();
      if (line.isEmpty || (line.startsWith('<') && line.endsWith('>'))) {
        continue;
      }
      var kind = PolicyBlockKind.paragraph;
      if (line.startsWith('## ')) {
        kind = PolicyBlockKind.heading;
        line = line.substring(3);
      } else if (line.startsWith('# ')) {
        kind = PolicyBlockKind.title;
        line = line.substring(2);
      } else if (line.startsWith('- ')) {
        kind = PolicyBlockKind.bullet;
        line = line.substring(2);
      }
      if (line.length > 1 && line.startsWith('_') && line.endsWith('_')) {
        line = line.substring(1, line.length - 1);
      }
      blocks.add(PolicyBlock(kind, line.split('**')));
    }
    return blocks;
  }

  static Future<List<PolicyBlock>> load(
    String languageCode, {
    AssetBundle? bundle,
  }) async =>
      parse(await (bundle ?? rootBundle).loadString(assetPath(languageCode)));
}

/// Parent-area page that shows the privacy policy. Links are plain text:
/// nothing here opens a browser.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key, this.bundle});

  final AssetBundle? bundle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context).textTheme;
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyTitle)),
      body: FutureBuilder<List<PolicyBlock>>(
        future: PrivacyPolicy.load(lang, bundle: bundle),
        builder: (context, snapshot) {
          final blocks = snapshot.data ?? const <PolicyBlock>[];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final block in blocks)
                Padding(
                  padding: EdgeInsets.only(
                    top: block.kind == PolicyBlockKind.heading ? 16 : 4,
                    bottom: 4,
                  ),
                  child: _BlockText(block: block, theme: theme),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _BlockText extends StatelessWidget {
  const _BlockText({required this.block, required this.theme});

  final PolicyBlock block;
  final TextTheme theme;

  @override
  Widget build(BuildContext context) {
    final style = switch (block.kind) {
      PolicyBlockKind.title => theme.headlineSmall,
      PolicyBlockKind.heading => theme.titleMedium,
      _ => theme.bodyMedium,
    };
    final text = Text.rich(
      TextSpan(
        style: style,
        children: [
          for (var i = 0; i < block.spans.length; i++)
            TextSpan(
              text: block.spans[i],
              style: i.isOdd
                  ? const TextStyle(fontWeight: FontWeight.bold)
                  : null,
            ),
        ],
      ),
    );
    if (block.kind != PolicyBlockKind.bullet) return text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('•  ', style: style),
        Expanded(child: text),
      ],
    );
  }
}
