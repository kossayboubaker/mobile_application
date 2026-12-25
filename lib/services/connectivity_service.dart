import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

enum ConnectionKind { offline, mobile, wifi, ethernet }

/// Surface minimale de connectivité, testable sans plugin natif.
abstract class ConnectivityStatus {
  bool get isOnline;
  bool get isMobile;
  bool get isUnmetered;
}

ConnectionKind connectionKindFromResults(List<ConnectivityResult> results) {
  if (results.contains(ConnectivityResult.ethernet)) return ConnectionKind.ethernet;
  if (results.contains(ConnectivityResult.wifi)) return ConnectionKind.wifi;
  if (results.contains(ConnectivityResult.mobile)) return ConnectionKind.mobile;
  return ConnectionKind.offline;
}

/// Service singleton de détection de connectivité réseau.
/// Écoute les changements et notifie les abonnés.
class ConnectivityService extends ChangeNotifier implements ConnectivityStatus {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal() {
    _init();
  }

  bool _isOnline = true;
  ConnectionKind _kind = ConnectionKind.wifi;

  @override
  bool get isOnline => _isOnline;
  ConnectionKind get kind => _kind;
  bool get isWifi => _kind == ConnectionKind.wifi;
  bool get isEthernet => _kind == ConnectionKind.ethernet;
  @override
  bool get isMobile => _kind == ConnectionKind.mobile;
  bool get isOffline => _kind == ConnectionKind.offline;
  @override
  bool get isUnmetered => _kind == ConnectionKind.wifi || _kind == ConnectionKind.ethernet;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Future<void> _init() async {
    final results = await Connectivity().checkConnectivity();
    _apply(results);

    _subscription = Connectivity().onConnectivityChanged.listen(_apply);
  }

  void _apply(List<ConnectivityResult> results) {
    final kind = connectionKindFromResults(results);
    final online = kind != ConnectionKind.offline;
    if (online != _isOnline || kind != _kind) {
      _isOnline = online;
      _kind = kind;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
