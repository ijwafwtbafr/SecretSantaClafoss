import 'package:material_ui/material_ui.dart';
import '../widgets/pill_app_bar.dart';
import 'package:provider/provider.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import '../state/app_state.dart';
import 'registrazione_screen.dart';
import '../services/api_client.dart';
import '../widgets/error_dialog.dart';
import '../widgets/loading_dialog.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 72),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.card_giftcard, size: 96, color: Colors.redAccent),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () => _creaStanza(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Crea stanza'),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => _uniscitiAStanza(context),
                    icon: const Icon(Icons.login),
                    label: const Text('Unisciti a una stanza'),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: PillAppBar(
              title: 'Secret Santa claFoss',
              titleCentered: true,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _creaStanza(BuildContext context) async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (_) => const RegistrazioneScreen(creaStanza: true),
      ),
    );
    if (result == null) return;
    if (!context.mounted) return;
    await context
        .read<AppState>()
        .creaStanza(result['username']!, result['lista']!);
  }

  Future<void> _uniscitiAStanza(BuildContext context) async {
    debugPrint('JOIN: start');

    final linkCtrl = TextEditingController();

    // Primo dialog: solo il campo link + pulsanti.
    final proceed = await showDialog<_JoinDialogResult>(
      context: context,
      builder: (_) => _JoinDialog(linkCtrl: linkCtrl),
    );
    debugPrint('JOIN: proceed=$proceed');

    if (proceed == null) return;
    if (!context.mounted) return;

    final rawLink = proceed.link.trim();
    if (rawLink.isEmpty) return;
    debugPrint('JOIN: rawLink=$rawLink');

    // Parse del link.
    final Uri? uri = Uri.tryParse(rawLink);
    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        (uri.queryParameters['k'] ?? '').isEmpty) {
      if (context.mounted) {
        await showErrorDialog(context, reason: ErrorReason.invalidLink);
      }
      return;
    }

    final aesKey = uri.queryParameters['k']!;
    final int port = uri.hasPort
        ? uri.port
        : (uri.scheme == 'https' ? 443 : 80);
    final baseUrl = '${uri.scheme}://${uri.host}:$port';

    // Dialog di caricamento condiviso: ping() dell'host con retry e timeout.
    if (!context.mounted) return;
    final pingClient = ApiClient(
      baseUrl: baseUrl,
      aesKeyBase64: aesKey,
    );
    final result = await showLoadingDialog(
      context,
      attempt: () async {
        await pingClient.ping();
        return true;
      },
    );

    if (!context.mounted) return;
    switch (result) {
      case LoadingResult.cancelled:
        if (context.mounted) {
          await showErrorDialog(context, reason: ErrorReason.cancelled);
        }
        return;
      case LoadingResult.timeout:
        if (context.mounted) {
          await showErrorDialog(context, reason: ErrorReason.timeout);
        }
        return;
      case LoadingResult.networkError:
        if (context.mounted) {
          await showErrorDialog(context, reason: ErrorReason.networkError);
        }
        return;
      case LoadingResult.success:
        break;
    }

    // Registrazione (username + lista). Riusa la schermata esistente.
    if (!context.mounted) return;
    final reg = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (_) => const RegistrazioneScreen(creaStanza: false),
      ),
    );
    if (reg == null) return;
    if (!context.mounted) return;

    try {
      await context.read<AppState>().uniscitiAStanza(
        baseUrl: baseUrl,
        aesKeyBase64: aesKey,
        username: reg['username']!,
        listaDesideri: reg['lista']!,
      );
    } on UsernameTakenException {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Username già in uso, scegline un altro'),
          ),
        );
      }
    } on HostUnreachableException {
      if (context.mounted) {
        await showErrorDialog(context, reason: ErrorReason.networkError);
      }
    } catch (_) {
      if (context.mounted) {
        await showErrorDialog(context, reason: ErrorReason.networkError);
      }
    } finally {
      await pingClient.close();
    }
  }
}

class _ScannerScreen extends StatelessWidget {
  const _ScannerScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scansiona QR')),
      body: ReaderWidget(
        onScan: (result) async {
          if (result.isValid && result.text != null) {
            Navigator.pop(context, result.text);
          }
        },
      ),
    );
  }
}

class _JoinDialogResult {
  final String link;
  final bool qrUsed;
  const _JoinDialogResult({required this.link, required this.qrUsed});
}

class _JoinDialog extends StatefulWidget {
  final TextEditingController linkCtrl;
  const _JoinDialog({required this.linkCtrl});

  @override
  State<_JoinDialog> createState() => _JoinDialogState();
}

class _JoinDialogState extends State<_JoinDialog> {
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Unisciti a una stanza'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: widget.linkCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Link della stanza',
                hintText: 'http://192.168.1.10:8080/?k=…',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final scanned = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const _ScannerScreen(),
                  ),
                );
                if (scanned == null) return;
                if (!mounted) return;
                if (!context.mounted) return;
                widget.linkCtrl.text = scanned;
                // QR valido: procedi automaticamente.
                Navigator.pop(
                  context,
                  _JoinDialogResult(link: scanned, qrUsed: true),
                );
              },
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scansiona QR'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(
              context,
              _JoinDialogResult(link: widget.linkCtrl.text, qrUsed: false),
            );
          },
          child: const Text('Avanti'),
        ),
      ],
    );
  }
}