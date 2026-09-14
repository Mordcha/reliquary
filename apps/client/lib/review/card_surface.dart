import 'package:flutter/material.dart';

import '../theme/colors.dart';

/// Strip tags for the G2 sample-HTML surface. Real Anki CSS/media wait on
/// a desktop webview; do not log the input.
String htmlToPlainText(String html) {
  var s = html;
  s = s.replaceAll(
    RegExp(r'<script[^>]*>[\s\S]*?</script>', caseSensitive: false),
    '',
  );
  s = s.replaceAll(
    RegExp(r'<style[^>]*>[\s\S]*?</style>', caseSensitive: false),
    '',
  );
  s = s.replaceAll(RegExp(r'<hr[^>]*>', caseSensitive: false), '\n\n');
  s = s.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
  s = s.replaceAll(
    RegExp(r'</(p|div|li|h[1-6]|tr)>', caseSensitive: false),
    '\n',
  );
  s = s.replaceAll(RegExp(r'<[^>]+>'), '');
  s = s
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'");
  s = s.replaceAll(RegExp(r'[ \t]+\n'), '\n');
  s = s.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return s.trim();
}

/// Center card surface. Sacred rectangle — no particles over text.
class AnkiCardWebView extends StatelessWidget {
  const AnkiCardWebView({
    super.key,
    required this.html,
    required this.paused,
    this.answerVisible = false,
    this.emptyMessage,
    this.onOpenOutpost,
    this.onOpenArchive,
    this.onOpenMap,
  });

  final String html;
  final bool paused;
  final bool answerVisible;
  final String? emptyMessage;
  final VoidCallback? onOpenOutpost;
  final VoidCallback? onOpenArchive;
  final VoidCallback? onOpenMap;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('anki-card-webview'),
      decoration: reliquaryPanel(
        fill: ReliquaryColors.voidBlack,
        border: ReliquaryColors.vaultGold,
      ),
      child: paused
          ? _PauseOverlay(
              onOpenOutpost: onOpenOutpost,
              onOpenArchive: onOpenArchive,
              onOpenMap: onOpenMap,
            )
          : _CardBody(
              html: html,
              answerVisible: answerVisible,
              emptyMessage: emptyMessage,
            ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({this.onOpenOutpost, this.onOpenArchive, this.onOpenMap});

  final VoidCallback? onOpenOutpost;
  final VoidCallback? onOpenArchive;
  final VoidCallback? onOpenMap;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      key: const Key('pause-overlay'),
      color: ReliquaryColors.voidBlack,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'PAUSED',
              style: TextStyle(
                color: ReliquaryColors.vaultGold,
                fontSize: 22,
                letterSpacing: 6,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Card hidden  ·  timer frozen  ·  Esc to resume',
              style: TextStyle(color: ReliquaryColors.goldDim, fontSize: 12),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PauseNav(
                  key: const Key('pause-outpost'),
                  label: 'OUTPOST',
                  onTap: onOpenOutpost,
                ),
                const SizedBox(width: 10),
                _PauseNav(
                  key: const Key('pause-archive'),
                  label: 'ARCHIVE',
                  onTap: onOpenArchive,
                ),
                const SizedBox(width: 10),
                _PauseNav(
                  key: const Key('pause-map'),
                  label: 'MAP',
                  onTap: onOpenMap,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PauseNav extends StatelessWidget {
  const _PauseNav({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: ReliquaryColors.charcoal,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            border: Border.all(
              color: enabled
                  ? ReliquaryColors.vaultGold
                  : ReliquaryColors.goldDim,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              color: enabled ? ReliquaryColors.ash : ReliquaryColors.goldDim,
              fontSize: 12,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _CardBody extends StatelessWidget {
  const _CardBody({
    required this.html,
    required this.answerVisible,
    this.emptyMessage,
  });

  final String html;
  final bool answerVisible;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    final plain = htmlToPlainText(html);
    final empty = plain.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: Text(
            answerVisible
                ? 'ANKI CARD WEBVIEW  ·  ANSWER'
                : 'ANKI CARD WEBVIEW',
            key: const Key('card-surface-label'),
            style: const TextStyle(
              color: ReliquaryColors.goldDim,
              fontSize: 10,
              letterSpacing: 1.4,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: DecoratedBox(
              decoration: const BoxDecoration(color: ReliquaryColors.cardPaper),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                child: empty
                    ? Text(
                        emptyMessage ?? 'No cards remaining',
                        key: const Key('card-empty'),
                        style: const TextStyle(
                          color: ReliquaryColors.goldDim,
                          fontSize: 16,
                        ),
                      )
                    : SingleChildScrollView(
                        child: SelectableText(
                          plain,
                          key: const Key('card-html-text'),
                          style: const TextStyle(
                            color: ReliquaryColors.voidBlack,
                            fontSize: 20,
                            height: 1.45,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
