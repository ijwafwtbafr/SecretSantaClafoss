import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

class HostUnreachableException implements Exception {
  final String message;
  HostUnreachableException([this.message = 'Host non raggiungibile']);
  @override
  String toString() => message;
}

class UsernameTakenException implements Exception {
  @override
  String toString() => 'Username già in uso';
}

class ServerErrorException implements Exception {
  final int statusCode;
  final String body;
  ServerErrorException(this.statusCode, this.body);
  @override
  String toString() => 'Errore server $statusCode: $body';
}

class ApiClient {
  final String baseUrl;
  final String aesKeyBase64;

  static const Duration requestTimeout = Duration(seconds: 8);

  WebSocketChannel? _ws;
  StreamController<Map<String, dynamic>>? _eventsController;
  StreamSubscription? _wsSub;

  ApiClient({required this.baseUrl, required this.aesKeyBase64});

  Stream<Map<String, dynamic>> get events =>
      _eventsController?.stream ?? const Stream.empty();

  void connectWebSocket(String username) {
    _eventsController ??= StreamController.broadcast();
    final base = Uri.parse(baseUrl.startsWith('http') ? baseUrl : 'http://$baseUrl');
    final wsUri = base.replace(scheme: 'ws', path: '/ws', query: null);
    _ws = WebSocketChannel.connect(wsUri);

    _wsSub = _ws!.stream.listen(
          (raw) {
        try {
          final m = jsonDecode(raw as String) as Map<String, dynamic>;
          _eventsController!.add(m);
        } catch (_) {}
      },
      onError: (Object _) {
        _eventsController?.add({'type': 'ws_error'});
      },
      onDone: () {
        _eventsController?.add({'type': 'ws_closed'});
      },
    );

    _ws!.sink.add(jsonEncode({'type': 'identify', 'username': username}));
  }

  void requestResult(String username) {
    _ws?.sink.add(jsonEncode({'type': 'request_result', 'username': username}));
  }

  Future<void> close() async {
    await _wsSub?.cancel();
    _wsSub = null;
    await _ws?.sink.close();
    _ws = null;
    await _eventsController?.close();
    _eventsController = null;
  }

  Future<bool> ping() async {
    try {
      final resp = await http
          .get(Uri.parse('$baseUrl/api/stato'))
          .timeout(requestTimeout);
      if (resp.statusCode == 200) return true;
      throw HostUnreachableException('Stato inatteso: ${resp.statusCode}');
    } on TimeoutException {
      throw HostUnreachableException('Timeout nella connessione');
    } on SocketException {
      throw HostUnreachableException('Errore di rete');
    } on HttpException {
      throw HostUnreachableException('Errore HTTP');
    }
  }

  Future<void> join(String username, String listaDesideri) async {
    try {
      final resp = await http
          .post(
        Uri.parse('$baseUrl/api/join'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'listaDesideri': listaDesideri,
        }),
      )
          .timeout(requestTimeout);
      if (resp.statusCode == 200) return;
      if (resp.statusCode == 409) throw UsernameTakenException();
      throw ServerErrorException(resp.statusCode, resp.body);
    } on TimeoutException {
      throw HostUnreachableException('Timeout nella registrazione');
    } on SocketException {
      throw HostUnreachableException('Errore di rete');
    } on HttpException {
      throw HostUnreachableException('Errore HTTP');
    }
  }

  Future<List<String>> partecipanti() async {
    try {
      final resp = await http
          .get(Uri.parse('$baseUrl/api/partecipanti'))
          .timeout(requestTimeout);
      if (resp.statusCode != 200) {
        throw ServerErrorException(resp.statusCode, resp.body);
      }
      final m = jsonDecode(resp.body) as Map<String, dynamic>;
      return (m['partecipanti'] as List).cast<String>();
    } on TimeoutException {
      throw HostUnreachableException('Timeout nel recupero partecipanti');
    } on SocketException {
      throw HostUnreachableException('Errore di rete');
    }
  }

  Future<void> avviaSorteggio(String hostToken) async {
    try {
      final resp = await http
          .post(
        Uri.parse('$baseUrl/api/sorteggio'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({'hostToken': hostToken}),
      )
          .timeout(requestTimeout);
      if (resp.statusCode == 200) return;
      if (resp.statusCode == 403) {
        throw ServerErrorException(403, 'Non sei host');
      }
      if (resp.statusCode == 400) {
        throw ServerErrorException(400, 'Partecipanti insufficienti');
      }
      throw ServerErrorException(resp.statusCode, resp.body);
    } on TimeoutException {
      throw HostUnreachableException('Timeout nell\'avvio del sorteggio');
    } on SocketException {
      throw HostUnreachableException('Errore di rete');
    }
  }
  Future<void> kickPartecipante(String hostToken, String username) async {
    try {
      final resp = await http
          .post(
        Uri.parse('$baseUrl/api/kick'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({'hostToken': hostToken, 'username': username}),
      )
          .timeout(requestTimeout);
      if (resp.statusCode == 200) return;
      if (resp.statusCode == 403) {
        throw ServerErrorException(403, 'Non sei host');
      }
      throw ServerErrorException(resp.statusCode, resp.body);
    } on TimeoutException {
      throw HostUnreachableException('Timeout nella rimozione');
    } on SocketException {
      throw HostUnreachableException('Errore di rete');
    }
  }
}