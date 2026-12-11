import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/partecipante.dart';
import '../models/risultato.dart';
import '../models/stanza_locale.dart';
import '../models/stato_stanza_host.dart';
import '../services/api_client.dart';
import '../services/crypto_service.dart';
import '../services/host_server.dart';
import '../services/storage_service.dart';

class AppState extends ChangeNotifier {
  final _storage = StorageService();
  StanzaLocale? stanza;
  HostServer? _hostServer;
  ApiClient? _apiClient;
  StatoStanzaHost? _statoHost;
  bool isOffline = false;
  List<String> partecipanti = [];
  StreamSubscription? _wsSub;
  String? _hostToken;

  Future<void> init() async {
    stanza = await _storage.load();
    if (stanza != null) {
      _tryReconnect();
    }
    notifyListeners();
  }

  Future<String> _getLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
        includeLinkLocal: false,
      );

      for (final iface in interfaces) {
        if (iface.name.startsWith('wlan') || iface.name.startsWith('en')) {
          if (iface.addresses.isNotEmpty) {
            return iface.addresses.first.address;
          }
        }
      }

      final excludedPrefixes = ['tun', 'tap', 'ppp', 'pptp', 'rmnet'];
      for (final iface in interfaces) {
        final isExcluded = excludedPrefixes.any(
              (prefix) => iface.name.startsWith(prefix),
        );
        if (!isExcluded && iface.addresses.isNotEmpty) {
          return iface.addresses.first.address;
        }
      }
    } catch (_) {}
    return '127.0.0.1';
  }

  Future<void> creaStanza(String username, String listaDesideri) async {
    final ip = await _getLocalIp();
    const port = 8080;
    final ipPort = '$ip:$port';
    final aesKey = CryptoService.randomKeyBase64();
    final hostToken = const Uuid().v4();
    _statoHost = StatoStanzaHost(hostToken: hostToken, aesKeyBase64: aesKey);
    _hostServer = HostServer(stato: _statoHost!, aesKeyBase64: aesKey);

    try {
      await _hostServer!.start(port);
    } catch (e, st) {
      print('ERRORE AVVIO SERVER: $e\n$st');
      rethrow;
    }

    stanza = StanzaLocale(
      idStanza: const Uuid().v4(),
      ruolo: Ruolo.host,
      indirizzoHost: 'http://$ipPort',
      mioUsername: username,
      miaListaDesideri: listaDesideri,
      aesKeyBase64: aesKey,
    );
    _hostToken = hostToken;
    await _storage.save(stanza!);

    _statoHost!.partecipanti.add(
      Partecipante(username: username, listaDesideri: listaDesideri),
    );
    partecipanti = _statoHost!.partecipanti.map((p) => p.username).toList();

    _connectAsClient();
    notifyListeners();
  }

  Future<void> uniscitiAStanza({
    required String baseUrl,
    required String aesKeyBase64,
    required String username,
    required String listaDesideri,
  }) async {
    final client = ApiClient(
      baseUrl: baseUrl,
      aesKeyBase64: aesKeyBase64,
    );
    await client.join(username, listaDesideri);

    stanza = StanzaLocale(
      idStanza: const Uuid().v4(),
      ruolo: Ruolo.partecipante,
      indirizzoHost: baseUrl,
      mioUsername: username,
      miaListaDesideri: listaDesideri,
      aesKeyBase64: aesKeyBase64,
    );
    _apiClient = client;
    await _storage.save(stanza!);
    _connectAsClient();
    notifyListeners();
  }

  void _connectAsClient() {
    if (stanza == null) return;
    if (stanza!.ruolo == Ruolo.partecipante) {
      _apiClient ??= ApiClient(
        baseUrl: stanza!.indirizzoHost,
        aesKeyBase64: stanza!.aesKeyBase64,
      );
      _apiClient!.connectWebSocket(stanza!.mioUsername);
      _wsSub = _apiClient!.events.listen(_onWsEvent);
      _refreshPartecipanti();
      _apiClient!.requestResult(stanza!.mioUsername);
    } else {
      _apiClient ??= ApiClient(
        baseUrl: 'http://127.0.0.1:8080',
        aesKeyBase64: stanza!.aesKeyBase64,
      );
      _apiClient!.connectWebSocket(stanza!.mioUsername);
      _wsSub = _apiClient!.events.listen(_onWsEvent);
    }
  }

  void _onWsEvent(Map<String, dynamic> ev) async {
    if (ev['type'] == 'partecipante_aggiunto') {
      partecipanti = (ev['partecipanti'] as List).cast<String>();
      isOffline = false;
      notifyListeners();
    } else if (ev['type'] == 'partecipante_rimosso') {
  partecipanti = (ev['partecipanti'] as List).cast<String>();
  notifyListeners();
    } else if (ev['type'] == 'sorteggio_avviato') {
      // in attesa del risultato personale
    } else if (ev['type'] == 'risultato') {
      final r = Risultato(
        usernameDestinatario: ev['usernameDestinatario'] as String,
        listaDesideriDestinatario: ev['listaDesideriDestinatario'] as String,
        timestampRicezione: DateTime.now(),
      );
      stanza!.risultato = r;
      stanza!.stato = StatoStanza.sorteggiato;
      await _storage.save(stanza!);
      notifyListeners();
    }
  }

  Future<void> _refreshPartecipanti() async {
    try {
      if (_apiClient != null && stanza != null) {
        partecipanti = await _apiClient!.partecipanti();
        isOffline = false;
        notifyListeners();
      }
    } catch (_) {
      isOffline = true;
      notifyListeners();
    }
  }

  Future<void> avviaSorteggio() async {
    if (stanza?.ruolo != Ruolo.host || _hostToken == null) return;
    try {
      await _apiClient!.avviaSorteggio(_hostToken!);
    } catch (_) {}
  }

  Future<void> kickPartecipante(String username) async {
    if (stanza?.ruolo != Ruolo.host || _hostToken == null) return;
    try {
      await _apiClient!.kickPartecipante(_hostToken!, username);
    } catch (_) {}
  }

  bool get canStartSorteggio => stanza?.ruolo == Ruolo.host;

  Future<void> esciDallaStanza() async {
    await _wsSub?.cancel();
    _wsSub = null;
    await _apiClient?.close();
    await _hostServer?.stop();
    await _storage.clear();
    stanza = null;
    _statoHost = null;
    _hostServer = null;
    _apiClient = null;
    partecipanti = [];
    _hostToken = null;
    notifyListeners();
  }

  Future<void> _tryReconnect() async {
    if (stanza == null) return;
    try {
      _connectAsClient();
      await Future.delayed(const Duration(seconds: 2));
      if (stanza!.stato == StatoStanza.inAttesa) {
        await _refreshPartecipanti();
      }
    } catch (_) {
      isOffline = true;
      notifyListeners();
    }
  }

  String? get linkCondivisione => stanza != null
      ? '${stanza!.indirizzoHost}/?k=${stanza!.aesKeyBase64}'
      : null;
}