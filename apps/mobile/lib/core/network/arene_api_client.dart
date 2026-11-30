import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Configuration réseau injectée à la compilation via `--dart-define=ARENE_API_URL=http://10.0.2.2:3001`.
/// Quand `ARENE_API_URL` est vide, l'application bascule automatiquement sur les dépôts locaux.
abstract final class AreneApiConfig {
  static const baseUrl = String.fromEnvironment('ARENE_API_URL');

  static bool get isConfigured => baseUrl.trim().isNotEmpty;
}

class AreneSession {
  const AreneSession({
    this.accessToken,
    this.userId,
    this.deviceId = 'mobile-default',
  });

  final String? accessToken;
  final String? userId;
  final String deviceId;

  bool get isAuthenticated => accessToken != null && accessToken!.isNotEmpty;

  AreneSession copyWith({
    String? accessToken,
    String? userId,
    String? deviceId,
  }) => AreneSession(
    accessToken: accessToken ?? this.accessToken,
    userId: userId ?? this.userId,
    deviceId: deviceId ?? this.deviceId,
  );
}

class AreneSessionNotifier extends Notifier<AreneSession> {
  @override
  AreneSession build() => const AreneSession();

  void setSession({
    required String accessToken,
    required String userId,
    String? deviceId,
  }) {
    state = state.copyWith(
      accessToken: accessToken,
      userId: userId,
      deviceId: deviceId,
    );
  }

  void clear() {
    state = const AreneSession();
  }
}

final areneSessionProvider =
    NotifierProvider<AreneSessionNotifier, AreneSession>(
      AreneSessionNotifier.new,
    );

class AreneApiClient {
  AreneApiClient({
    required this.baseUrl,
    required String? Function() readToken,
  }) : _readToken = readToken,
       dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: const Duration(seconds: 8),
           receiveTimeout: const Duration(seconds: 8),
           headers: {'Content-Type': 'application/json'},
         ),
       ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  final String baseUrl;
  final String? Function() _readToken;
  final Dio dio;

  String? get accessToken => _readToken();

  static String extractErrorMessage(
    Object error, {
    String fallback = 'Connexion au serveur impossible.',
  }) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map<String, dynamic>) {
        final msg = data['message'];
        if (msg is String && msg.isNotEmpty) return msg;
      }
      if (error.message != null && error.message!.isNotEmpty) {
        return error.message!;
      }
    }
    return fallback;
  }
}

final areneApiClientProvider = Provider<AreneApiClient>((ref) {
  return AreneApiClient(
    baseUrl: AreneApiConfig.baseUrl,
    readToken: () => ref.read(areneSessionProvider).accessToken,
  );
});
