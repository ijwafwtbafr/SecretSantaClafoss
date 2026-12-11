import 'partecipante.dart';

class StatoStanzaHost {
  final List<Partecipante> partecipanti = [];
  bool sorteggioEseguito = false;
  Map<String, String> abbinamenti = {};
  final String hostToken;
  final String aesKeyBase64;

  StatoStanzaHost({required this.hostToken, required this.aesKeyBase64});
}