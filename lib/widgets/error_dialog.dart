import 'package:flutter/material.dart';

/// Motivo dell'errore mostrato nel dialog.
/// Ogni valore corrisponde a una riga 2 diversa nel dialog.
enum ErrorReason {
  cancelled,
  timeout,
  invalidLink,
  invalidQr,
  networkError,
  roomUnavailable,
}

/// Mostra un dialog di errore bloccante.
///
/// Usato solo per errori che impediscono di proseguire (connessione fallita,
/// link/QR invalido, stanza non più disponibile). Per errori correggibili
/// senza cambio schermata (username vuoto, duplicato, partecipanti
/// insufficienti) usare invece SnackBar.
Future<void> showErrorDialog(
    BuildContext context, {
      required ErrorReason reason,
    }) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ErrorDialog(reason: reason),
  );
}

class _ErrorDialog extends StatelessWidget {
  final ErrorReason reason;

  const _ErrorDialog({required this.reason});

  String get _subtitle {
    switch (reason) {
      case ErrorReason.cancelled:
        return 'Connessione interrotta dall\'utente';
      case ErrorReason.timeout:
        return 'Timeout: verifica di essere connesso alla stessa Wi-Fi di chi ha creato la stanza';
      case ErrorReason.invalidLink:
        return 'Link non valido, controlla se è quello giusto, o crea una nuova stanza';
      case ErrorReason.invalidQr:
        return 'QR non valido, riprova la scansione, o crea una nuova stanza';
      case ErrorReason.networkError:
        return 'Impossibile raggiungere l\'host, verifica la connessione Wi-Fi';
      case ErrorReason.roomUnavailable:
        return 'Stanza non più disponibile, creane una nuova';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          const CircleAvatar(
            radius: 32,
            backgroundColor: Colors.red,
            child: Icon(Icons.error, color: Colors.white, size: 40),
          ),
          const SizedBox(height: 16),
          const Text(
            'Errore: impossibile connettersi alla stanza',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          Text(_subtitle, textAlign: TextAlign.center),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    );
  }
}