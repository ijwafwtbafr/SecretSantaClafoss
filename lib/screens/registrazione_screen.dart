import 'package:material_ui/material_ui.dart';
import '../widgets/pill_app_bar.dart';

class RegistrazioneScreen extends StatefulWidget {
  final bool creaStanza;
  const RegistrazioneScreen({super.key, required this.creaStanza});

  @override
  State<RegistrazioneScreen> createState() => _RegistrazioneScreenState();
}

class _RegistrazioneScreenState extends State<RegistrazioneScreen> {
  final _userCtrl = TextEditingController();
  final _listaCtrl = TextEditingController();

  @override
  void dispose() {
    _userCtrl.dispose();
    _listaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 88),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _userCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Il tuo username',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _listaCtrl,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'La tua lista dei desideri',
                      hintText: 'Es. Calze, un libro, https://...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      final u = _userCtrl.text.trim();
                      if (u.isEmpty) return;
                      Navigator.pop(context, {
                        'username': u,
                        'lista': _listaCtrl.text,
                      });
                    },
                    child: const Text('Fatto'),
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
              title: widget.creaStanza ? 'Crea stanza' : 'Registrati',
            ),
          ),
        ],
      ),
    );
  }
}