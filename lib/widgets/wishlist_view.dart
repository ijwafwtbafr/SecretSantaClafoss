import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:url_launcher/url_launcher.dart';

/// Widget con lista scrollabile internamente.
/// I link http/https sono evidenziati e cliccabili (apertura esterna
/// via `launchUrl` — richiede aggiungere `url_launcher` se serve).
class WishlistView extends StatelessWidget {
  final String lista;
  const WishlistView({super.key, required this.lista});

  @override
  Widget build(BuildContext context) {
    final spans = _buildSpans(context, lista);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        child: SelectableText.rich(TextSpan(children: spans)),
      ),
    );
  }

  List<InlineSpan> _buildSpans(BuildContext context, String text) {
    final regex = RegExp(r'https?://[^\s]+');
    final spans = <InlineSpan>[];
    int last = 0;
    for (final m in regex.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      final url = m.group(0)!;
      spans.add(TextSpan(
        text: url,
        style: TextStyle(
          color: Colors.blue,
          decoration: TextDecoration.underline,
        ),
        recognizer: TapGestureRecognizer()
          ..onTap = () async {
            final uri = Uri.tryParse(url);
            if (uri != null && await canLaunchUrl(uri)) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          },
      ));
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return spans;
  }
}