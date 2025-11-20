import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';


enum RealTimeConnectionStatus{
  connecting,
  connected,
  disconnected,
  reconnecting,
}

class FirestoreConnectionStatus {
  final Stream<DocumentSnapshot<Map<String, dynamic>>> Function() _streamFactory;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _subscription;
  final _statusController = StreamController<RealTimeConnectionStatus>.broadcast();

  Stream<RealTimeConnectionStatus> get statusStream => _statusController.stream;

  FirestoreConnectionStatus(this._streamFactory);

  void start() {
    _setStatus(RealTimeConnectionStatus.connecting);
    _subscribe();
  }

  void _subscribe() {
    _subscription = _streamFactory().listen(
      (snap) {
        _setStatus(RealTimeConnectionStatus.connected);
      },
      onError: (err) {
        _setStatus(RealTimeConnectionStatus.disconnected);
        Future.delayed(const Duration(seconds: 2), () {
          _setStatus(RealTimeConnectionStatus.reconnecting);
          _subscription?.cancel();
          _subscribe();
        });
      },
      onDone: () {
        _setStatus(RealTimeConnectionStatus.disconnected);
      },
      cancelOnError: true,
    );
  }

  void _setStatus(RealTimeConnectionStatus status) {
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  void dispose() {
    _subscription?.cancel();
    _statusController.close();
  }
}
