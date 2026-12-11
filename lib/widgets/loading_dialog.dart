import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

/// Esito del dialog di caricamento condiviso.
enum LoadingResult {
  success,
  timeout,
  cancelled,
  networkError,
}

/// Mostra un dialog di caricamento modale con:
/// - CircularProgressIndicator
/// - testo "Connessione alla stanza…"
/// - pulsante "Annulla" sempre visibile
/// - timeout totale di 30 secondi
/// - retry con backoff esponenziale (2s, 4s, 8s, 16s) se [attempt] fallisce
///
/// [attempt] deve restituire `true` in caso di successo, `false` in caso di
/// fallimento (verrà ritentato fino al timeout) o lanciare un'eccezione
/// (verrà considerata un fallimento e ritentata).
Future<LoadingResult> showLoadingDialog(
    BuildContext context, {
      required Future<bool> Function() attempt,
      Duration timeout = const Duration(seconds: 30),
    }) async {
  final result = await showDialog<LoadingResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _LoadingDialog(attempt: attempt, timeout: timeout),
  );
  return result ?? LoadingResult.cancelled;
}

class _LoadingDialog extends StatefulWidget {
  final Future<bool> Function() attempt;
  final Duration timeout;

  const _LoadingDialog({required this.attempt, required this.timeout});

  @override
  State<_LoadingDialog> createState() => _LoadingDialogState();
}

class _LoadingDialogState extends State<_LoadingDialog> {
  bool _cancelled = false;
  Timer? _deadlineTimer;
  final Stopwatch _stopwatch = Stopwatch();

  @override
  void initState() {
    super.initState();
    _stopwatch.start();
    _deadlineTimer = Timer(widget.timeout, () {
      if (!mounted || _cancelled) return;
      Navigator.of(context).pop(LoadingResult.timeout);
    });
    _runAttempts();
  }

  Future<void> _runAttempts() async {
    // Backoff esponenziale: 0s, 2s, 4s, 8s, 16s
    const delays = <Duration>[
      Duration.zero,
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
      Duration(seconds: 16),
    ];

    for (final delay in delays) {
      if (_cancelled || !mounted) return;

      if (delay > Duration.zero) {
        await Future<void>.delayed(delay);
        if (_cancelled || !mounted) return;
      }

      // Se il timeout globale è già scattato, fermati.
      if (_stopwatch.elapsed >= widget.timeout) return;

      try {
        final ok = await widget.attempt();
        if (_cancelled || !mounted) return;
        if (ok) {
          Navigator.of(context).pop(LoadingResult.success);
          return;
        }
      } on TimeoutException {
        // trattato come fallimento, passa al prossimo tentativo
      } on SocketException {
        // trattato come fallimento
      } on HttpException {
        // trattato come fallimento
      } catch (_) {
        // qualsiasi altro errore: fallimento, ritenta
      }
    }

    // Tentativi esauriti senza successo e senza timeout globale.
    if (!_cancelled && mounted) {
      Navigator.of(context).pop(LoadingResult.networkError);
    }
  }

  @override
  void dispose() {
    _deadlineTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            SizedBox(height: 8),
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text('Connessione alla stanza…', textAlign: TextAlign.center),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _cancelled = true;
              Navigator.of(context).pop(LoadingResult.cancelled);
            },
            child: const Text('Annulla'),
          ),
        ],
      ),
    );
  }
}