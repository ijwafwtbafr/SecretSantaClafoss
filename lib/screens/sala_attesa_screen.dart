import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../widgets/countdown_dialog.dart';
import '../widgets/pill_app_bar.dart';
import '../widgets/share_panel.dart';

class SalaAttesaScreen extends StatelessWidget {
  const SalaAttesaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 88),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Partecipanti:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView(
                      children: state.partecipanti
                          .map((u) => ListTile(
                        leading: const Icon(Icons.person),
                        title: Text(u),
                        trailing: state.canStartSorteggio
                            ? IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            await state.kickPartecipante(u);
                          },
                        )
                            : null,
                      ))
                          .toList(),
                    ),
                  ),
                  if (state.canStartSorteggio)
                    ElevatedButton.icon(
                      onPressed: () async {
                        await state.avviaSorteggio();
                      },
                      icon: const Icon(Icons.casino),
                      label: const Text('Avvia sorteggio'),
                    )
                  else
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          '⏳ In attesa che l\'host avvii il sorteggio...',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: PillAppBar(
              title: 'Sala d\'attesa',
              actions: [
                if (state.canStartSorteggio)
                  IconButton(
                    icon: const Icon(Icons.share, color: Colors.white),
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      builder: (_) => SharePanel(
                        link: state.linkCondivisione ?? '',
                      ),
                    ),
                  ),
                IconButton(
                  icon: const Icon(Icons.logout, color: Colors.white),
                  onPressed: () async {
                    final ok = await showCountdownDialog(context);
                    if (ok == true && context.mounted) {
                      await state.esciDallaStanza();
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}