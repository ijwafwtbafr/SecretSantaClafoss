import 'dart:math';
import '../models/partecipante.dart';

class SorteggioService {
  /// Permutazione casuale con seed sicuro, senza auto-abbinamenti.
  /// Se [noMutual] è true, esclude anche gli abbinamenti reciproci.
  static Map<String, String> esegui(
      List<Partecipante> partecipanti, {
        bool noMutual = false,
        int maxTentativi = 200,
      }) {
    if (partecipanti.length < 2) {
      throw ArgumentError('Servono almeno 2 partecipanti');
    }
    final random = Random.secure();
    final names = partecipanti.map((p) => p.username).toList();

    for (var t = 0; t < maxTentativi; t++) {
      final shuffled = List<String>.from(names)..shuffle(random);
      final map = <String, String>{};
      var ok = true;
      for (var i = 0; i < names.length; i++) {
        final from = names[i];
        final to = shuffled[i];
        if (from == to) { ok = false; break; }
        if (noMutual) {
          if (map.containsKey(to) && map[to] == from) { ok = false; break; }
        }
        map[from] = to;
      }
      if (ok) return map;
    }
    throw StateError('Impossibile trovare un abbinamento valido');
  }
}