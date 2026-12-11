import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../widgets/countdown_dialog.dart';

class OfflineWaitingScreen extends StatelessWidget {
  const OfflineWaitingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off, size: 72, color: Colors.orange),
              const SizedBox(height: 16),
              const Text(
                'In attesa del sorteggio.\nSei offline: riconnettiti alla rete per ricevere il risultato.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () async {
                  final ok = await showCountdownDialog(context);
                  if (ok == true && context.mounted) {
                    await context.read<AppState>().esciDallaStanza();
                  }
                },
                child: const Text('Esci dalla stanza'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}