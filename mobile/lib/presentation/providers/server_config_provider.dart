import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../data/local/local_storage_service.dart';

class ServerUrlHelper {
  ServerUrlHelper._();

  static ({String? normalized, String? error, bool isInsecureNonLocal})
  validateAndNormalize(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) {
      return (normalized: '', error: null, isInsecureNonLocal: false);
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.trim().isEmpty) {
      return (
        normalized: null,
        error:
            'URL harus diawali http:// atau https:// dengan alamat host valid.',
        isInsecureNonLocal: false,
      );
    }

    final normalizedUri = (uri.path.isEmpty || uri.path == '/')
        ? uri.replace(path: '/api')
        : uri;
    final host = normalizedUri.host.toLowerCase();
    final isLocalHost =
        host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2';
    final isInsecureNonLocal =
        normalizedUri.scheme == 'http' && !isLocalHost;

    final result = normalizedUri.toString().replaceAll(RegExp(r'/+$'), '');
    return (
      normalized: result,
      error: null,
      isInsecureNonLocal: isInsecureNonLocal,
    );
  }
}

class ServerConfigState {
  final String? customBaseUrl;

  const ServerConfigState({this.customBaseUrl});

  String get effectiveBaseUrl =>
      (customBaseUrl != null && customBaseUrl!.isNotEmpty)
          ? customBaseUrl!
          : ApiConstants.baseUrl;

  bool get isCustom => customBaseUrl != null && customBaseUrl!.isNotEmpty;
}

class ServerConfigNotifier extends Notifier<ServerConfigState> {
  @override
  ServerConfigState build() {
    final saved = ref.read(localStorageServiceProvider).getServerBaseUrl();
    return ServerConfigState(customBaseUrl: saved);
  }

  Future<String?> setServerUrl(String raw) async {
    final check = ServerUrlHelper.validateAndNormalize(raw);
    if (check.error != null) {
      return check.error;
    }

    final next = check.normalized == null || check.normalized!.isEmpty
        ? null
        : check.normalized;
    await ref.read(localStorageServiceProvider).saveServerBaseUrl(next);
    state = ServerConfigState(customBaseUrl: next);
    return null;
  }

  Future<void> resetToDefault() async {
    await ref.read(localStorageServiceProvider).saveServerBaseUrl(null);
    state = const ServerConfigState(customBaseUrl: null);
  }
}

final serverConfigProvider =
    NotifierProvider<ServerConfigNotifier, ServerConfigState>(
  ServerConfigNotifier.new,
);
