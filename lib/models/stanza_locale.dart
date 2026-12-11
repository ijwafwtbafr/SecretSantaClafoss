import 'risultato.dart';

enum StatoStanza { inAttesa, sorteggiato }
enum Ruolo { host, partecipante }

class StanzaLocale {
  final String idStanza;
  final Ruolo ruolo;
  final String indirizzoHost;
  final String mioUsername;
  final String miaListaDesideri;
  Risultato? risultato;
  StatoStanza stato;
  final String aesKeyBase64;

  StanzaLocale({
    required this.idStanza,
    required this.ruolo,
    required this.indirizzoHost,
    required this.mioUsername,
    required this.miaListaDesideri,
    required this.aesKeyBase64,
    this.risultato,
    this.stato = StatoStanza.inAttesa,
  });

  Map<String, dynamic> toJson() => {
    'idStanza': idStanza,
    'ruolo': ruolo.name,
    'indirizzoHost': indirizzoHost,
    'mioUsername': mioUsername,
    'miaListaDesideri': miaListaDesideri,
    'aesKeyBase64': aesKeyBase64,
    'risultato': risultato?.toJson(),
    'stato': stato.name,
  };

  factory StanzaLocale.fromJson(Map<String, dynamic> json) => StanzaLocale(
    idStanza: json['idStanza'] as String,
    ruolo: Ruolo.values.byName(json['ruolo'] as String),
    indirizzoHost: json['indirizzoHost'] as String,
    mioUsername: json['mioUsername'] as String,
    miaListaDesideri: json['miaListaDesideri'] as String,
    aesKeyBase64: json['aesKeyBase64'] as String,
    risultato: json['risultato'] != null
        ? Risultato.fromJson(json['risultato'] as Map<String, dynamic>)
        : null,
    stato: StatoStanza.values.byName(json['stato'] as String),
  );
}