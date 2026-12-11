class Risultato {
  final String usernameDestinatario;
  final String listaDesideriDestinatario;
  final DateTime timestampRicezione;

  Risultato({
    required this.usernameDestinatario,
    required this.listaDesideriDestinatario,
    required this.timestampRicezione,
  });

  Map<String, dynamic> toJson() => {
    'usernameDestinatario': usernameDestinatario,
    'listaDesideriDestinatario': listaDesideriDestinatario,
    'timestampRicezione': timestampRicezione.toIso8601String(),
  };

  factory Risultato.fromJson(Map<String, dynamic> j) => Risultato(
    usernameDestinatario: j['usernameDestinatario'] as String,
    listaDesideriDestinatario: j['listaDesideriDestinatario'] as String,
    timestampRicezione: DateTime.parse(j['timestampRicezione'] as String),
  );
}