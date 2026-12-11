import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/partecipante.dart';
import '../models/stato_stanza_host.dart';
import 'sorteggio_service.dart';

class HostServer {
  final StatoStanzaHost stato;
  final String aesKeyBase64;
  HttpServer? _server;
  final Map<String, WebSocketChannel> _clients = {};
  final List<WebSocketChannel> _allSockets = [];
  bool noMutual = false;

  HostServer({required this.stato, required this.aesKeyBase64});

  Future<int> start(int preferredPort) async {
    final router = Router();

    router.post('/api/join', (Request req) async {
      try {
        final bodyString = await req.readAsString();
        final body = jsonDecode(bodyString) as Map<String, dynamic>;
        final username = (body['username'] as String).trim();
        final lista = body['listaDesideri'] as String;
        if (username.isEmpty) {
          return Response(400, body: jsonEncode({'error': 'username vuoto'}));
        }
        if (stato.partecipanti.any((p) => p.username == username)) {
          return Response(409, body: jsonEncode({'error': 'username già in uso'}));
        }
        final p = Partecipante(username: username, listaDesideri: lista);
        stato.partecipanti.add(p);
        _broadcast('partecipante_aggiunto', {
          'username': username,
          'partecipanti': stato.partecipanti.map((e) => e.username).toList(),
        });
        return Response.ok(jsonEncode({'ok': true}));
      } catch (e) {
        print('ERRORE JOIN: $e');
        return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
      }
    });

    router.get('/api/partecipanti', (Request req) {
      return Response.ok(jsonEncode({
        'partecipanti': stato.partecipanti.map((e) => e.username).toList(),
        'sorteggioEseguito': stato.sorteggioEseguito,
      }));
    });

    router.get('/api/stato', (Request req) {
      return Response.ok(jsonEncode({
        'partecipanti': stato.partecipanti.map((e) => e.username).toList(),
        'sorteggioEseguito': stato.sorteggioEseguito,
      }));
    });

    router.get('/api/risultato', (Request req) {
      final username = req.url.queryParameters['username'] ?? '';
      if (!stato.sorteggioEseguito || !stato.abbinamenti.containsKey(username)) {
        return Response(404, body: jsonEncode({'error': 'risultato non disponibile'}));
      }
      final destUsername = stato.abbinamenti[username]!;
      final dest = stato.partecipanti.firstWhere((x) => x.username == destUsername);
      return Response.ok(
        jsonEncode({
          'usernameDestinatario': dest.username,
          'listaDesideriDestinatario': dest.listaDesideri,
        }),
        headers: {'content-type': 'application/json'},
      );
    });

    router.post('/api/kick', (Request req) async {
      try {
        final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
        final token = body['hostToken'] as String?;
        if (token != stato.hostToken) {
          return Response(403, body: jsonEncode({'error': 'non sei host'}));
        }
        final username = body['username'] as String?;
        if (username == null || username.isEmpty) {
          return Response(400, body: jsonEncode({'error': 'username mancante'}));
        }
        stato.partecipanti.removeWhere((p) => p.username == username);
        _clients.remove(username)?.sink.close();
        _broadcast('partecipante_rimosso', {
          'username': username,
          'partecipanti': stato.partecipanti.map((e) => e.username).toList(),
        });
        return Response.ok(jsonEncode({'ok': true}));
      } catch (e) {
        return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
      }
    });

    router.post('/api/sorteggio', (Request req) async {
      try {
        final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
        final token = body['hostToken'] as String?;
        if (token != stato.hostToken) {
          return Response(403, body: jsonEncode({'error': 'non sei host'}));
        }
        if (stato.sorteggioEseguito) {
          return Response.ok(jsonEncode({'ok': true, 'already': true}));
        }
        if (stato.partecipanti.length < 2) {
          return Response(400, body: jsonEncode({'error': 'servono almeno 2 partecipanti'}));
        }
        stato.abbinamenti = SorteggioService.esegui(
            stato.partecipanti, noMutual: noMutual);
        stato.sorteggioEseguito = true;
        _broadcast('sorteggio_avviato', {});
        for (final p in stato.partecipanti) {
          final destUsername = stato.abbinamenti[p.username]!;
          final dest = stato.partecipanti.firstWhere((x) => x.username == destUsername);
          _sendToUser(p.username, 'risultato', {
            'usernameDestinatario': dest.username,
            'listaDesideriDestinatario': dest.listaDesideri,
          });
        }
        return Response.ok(jsonEncode({'ok': true}));
      } catch (e) {
        return Response.internalServerError(body: jsonEncode({'error': e.toString()}));
      }
    });

    final wsHandler = webSocketHandler((WebSocketChannel ws, String? proto) {
      _allSockets.add(ws);
      ws.stream.listen((msg) {
        try {
          final m = jsonDecode(msg as String) as Map<String, dynamic>;
          if (m['type'] == 'identify') {
            final u = m['username'] as String;
            _clients[u] = ws;
          } else if (m['type'] == 'ping') {
            ws.sink.add(jsonEncode({'type': 'pong'}));
          } else if (m['type'] == 'request_result') {
            final u = m['username'] as String;
            if (stato.sorteggioEseguito && stato.abbinamenti.containsKey(u)) {
              final dest = stato.partecipanti
                  .firstWhere((x) => x.username == stato.abbinamenti[u]);
              ws.sink.add(jsonEncode({
                'type': 'risultato',
                'usernameDestinatario': dest.username,
                'listaDesideriDestinatario': dest.listaDesideri,
              }));
            }
          }
        } catch (_) {}
      }, onDone: () {
        _allSockets.remove(ws);
        _clients.removeWhere((_, v) => v == ws);
      });
    });

    router.get('/ws', (Request req) => wsHandler(req));

    router.get('/', (Request req) => _serveWebFile(req, 'index.html'));
    router.get('/<file>', (Request req, String file) => _serveWebFile(req, file));
    router.get('/<dir>/<file>', (Request req, String dir, String file) =>
        _serveWebFile(req, '$dir/$file'));

    final handler = const Pipeline()
        .addMiddleware(_corsMiddleware())
        .addHandler(router.call);

    _server = await shelf_io.serve(handler, InternetAddress.anyIPv4, preferredPort);
    return _server!.port;
  }

  Future<Response> _serveWebFile(Request req, String name) async {
    try {
      final safeName = name.replaceAll('..', '').replaceAll('\\', '/');
      final assetPath = 'assets/web/$safeName';
      final ByteData data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List();
      return Response.ok(bytes, headers: {
        'content-type': _mime(safeName),
        'cache-control': 'no-store',
      });
    } catch (_) {
      return Response.notFound('Asset non trovato: $name');
    }
  }

  String _mime(String name) {
    if (name.endsWith('.html')) return 'text/html; charset=utf-8';
    if (name.endsWith('.js')) return 'text/javascript; charset=utf-8';
    if (name.endsWith('.css')) return 'text/css; charset=utf-8';
    if (name.endsWith('.png')) return 'image/png';
    return 'application/octet-stream';
  }

  Middleware _corsMiddleware() {
    return (Handler inner) {
      return (Request req) async {
        if (req.method == 'OPTIONS') {
          return Response.ok('', headers: _corsHeaders());
        }
        final resp = await inner(req);
        return resp.change(headers: {...resp.headers, ..._corsHeaders()});
      };
    };
  }

  Map<String, String> _corsHeaders() => {
    'access-control-allow-origin': '*',
    'access-control-allow-methods': 'GET, POST, OPTIONS',
    'access-control-allow-headers': 'content-type',
  };

  void _broadcast(String type, Map<String, dynamic> data) {
    final msg = jsonEncode({'type': type, ...data});
    for (final ws in List.of(_allSockets)) {
      try { ws.sink.add(msg); } catch (_) {}
    }
  }

  void _sendToUser(String username, String type, Map<String, dynamic> data) {
    final ws = _clients[username];
    if (ws != null) {
      try {
        ws.sink.add(jsonEncode({'type': type, ...data}));
      } catch (_) {}
    }
  }

  Future<void> stop() async {
    for (final ws in List.of(_allSockets)) {
      try { await ws.sink.close(); } catch (_) {}
    }
    await _server?.close(force: true);
  }
}