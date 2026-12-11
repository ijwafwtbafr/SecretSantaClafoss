import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../widgets/countdown_dialog.dart';
import '../widgets/pill_app_bar.dart';
import '../widgets/salva_dialog.dart';
import '../widgets/wishlist_view.dart';
import '../widgets/confetti_overlay.dart';

class RisultatoScreen extends StatelessWidget {
  const RisultatoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final r = state.stanza?.risultato;
    if (r == null) return const SizedBox.shrink();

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
                  Text(
                    'Sei il Babbo Natale segreto di:',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    r.usernameDestinatario,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: WishlistView(lista: r.listaDesideriDestinatario),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => showSalvaDialog(context, r),
                        icon: const Icon(Icons.save_alt),
                        label: const Text('Salva'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await showCountdownDialog(context);
                          if (ok == true && context.mounted) {
                            await state.esciDallaStanza();
                          }
                        },
                        icon: const Icon(Icons.logout),
                        label: const Text('Esci'),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ),
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: PillAppBar(title: 'Il tuo risultato'),

          ),
          const Positioned.fill(child: ConfettiOverlay()),
        ],
      ),
    );
  }
}