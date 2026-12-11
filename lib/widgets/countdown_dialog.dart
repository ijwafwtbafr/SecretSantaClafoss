import 'dart:async';
import 'package:material_ui/material_ui.dart';

Future<bool?> showCountdownDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _CountdownDialog(),
  );
}

class _CountdownDialog extends StatefulWidget {
  const _CountdownDialog();

  @override
  State<_CountdownDialog> createState() => _CountdownDialogState();
}

class _CountdownDialogState extends State<_CountdownDialog> {
  int _remaining = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        _remaining--;
        if (_remaining <= 0) t.cancel();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canConfirm = _remaining <= 0;
    return AlertDialog(
      title: const Text('Esci dalla stanza?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('I dati locali verranno cancellati.'),
          const SizedBox(height: 12),
          CircularProgressIndicator(
            value: (3 - _remaining) / 3,
          ),
          const SizedBox(height: 8),
          Text(canConfirm ? 'Ora puoi confermare' : 'Attendi $_remaining…'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Annulla'),
        ),
        TextButton(
          onPressed: canConfirm ? () => Navigator.pop(context, true) : null,
          child: const Text('Esci'),
        ),
      ],
    );
  }
}