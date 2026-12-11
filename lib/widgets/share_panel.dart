import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

class SharePanel extends StatelessWidget {
  final String link;
  const SharePanel({super.key, required this.link});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Condividi la stanza',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 16),
          if (link.isNotEmpty)
            QrImageView(
              data: link,
              size: 220,
              backgroundColor: Colors.white,
            ),
          const SizedBox(height: 16),
          SelectableText(
            link,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              SharePlus.instance.share(
                ShareParams(
                  text: 'Unisciti alla mia stanza Babbo Natale Segreto!\n'
                      'Link: $link',
                ),
              );
            },
            icon: const Icon(Icons.share),
            label: const Text('Condividi'),
          ),
        ],
      ),
    );
  }
}