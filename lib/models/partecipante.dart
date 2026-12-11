class Partecipante {
  final String username;
  final String listaDesideri;
  String? indirizzoClient;

  Partecipante({
    required this.username,
    required this.listaDesideri,
    this.indirizzoClient,
  });

  Map<String, dynamic> toJson() => {
    'username': username,
    'listaDesideri': listaDesideri,
  };

  factory Partecipante.fromJson(Map<String, dynamic> j) => Partecipante(
    username: j['username'] as String,
    listaDesideri: j['listaDesideri'] as String,
  );
}