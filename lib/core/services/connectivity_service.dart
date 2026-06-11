import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  ConnectivityService._();

  static final _connectivity = Connectivity();

  static Future<bool> get isOnline async {
    final result = await _connectivity.checkConnectivity();
    return result != ConnectivityResult.none;
  }

  static Stream<bool> get onlineStream =>
      _connectivity.onConnectivityChanged.map((r) => r != ConnectivityResult.none);
}
