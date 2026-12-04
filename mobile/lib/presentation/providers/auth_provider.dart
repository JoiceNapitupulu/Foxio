import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final UserEntity? user;
  final String? errorMessage;
  final bool isSubmitting;
  final bool isUpdatingAvatar;
  final bool isLocalOnly;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
    this.isSubmitting = false,
    this.isUpdatingAvatar = false,
    this.isLocalOnly = false,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserEntity? user,
    String? errorMessage,
    bool? isSubmitting,
    bool? isUpdatingAvatar,
    bool? isLocalOnly,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isUpdatingAvatar: isUpdatingAvatar ?? this.isUpdatingAvatar,
      isLocalOnly: isLocalOnly ?? this.isLocalOnly,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    // Automatically transition to unauthenticated if Dio receives 401
    ref.listen<int>(unauthorizedEventProvider, (prev, next) {
      if (prev != null && next > prev) {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    });
    return const AuthState();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> checkAuthStatus() async {
    state = state.copyWith(status: AuthStatus.loading, clearError: true);
    try {
      final user = await _repo.restoreSession();
      if (user != null) {
        state = state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          isLocalOnly: _repo.isLocalOnlyMode(),
        );
        return;
      }
    } catch (_) {
      // Fallback to unauthenticated when storage fails unexpectedly
    }
    state = state.copyWith(
      status: AuthStatus.unauthenticated,
      isLocalOnly: false,
      clearUser: true,
    );
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final user = await _repo.login(email: email, password: password);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isSubmitting: false,
        isLocalOnly: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: DioClient.parseErrorMessage(e),
      );
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final user = await _repo.register(
        email: email,
        password: password,
        displayName: displayName,
      );
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isSubmitting: false,
        isLocalOnly: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: DioClient.parseErrorMessage(e),
      );
      return false;
    }
  }

  Future<void> continueOffline({String displayName = 'Fox Friend'}) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    final user = await _repo.enterLocalOnlyMode(displayName: displayName);
    state = state.copyWith(
      status: AuthStatus.authenticated,
      user: user,
      isSubmitting: false,
      isLocalOnly: true,
    );
  }

  Future<bool> updateAvatar({
    String? avatarData,
    bool clearAvatar = false,
  }) async {
    final currentUser = state.user;
    if (currentUser == null) return false;

    final nextAvatar = clearAvatar ? null : avatarData?.trim();
    final optimisticUser = currentUser.copyWith(
      avatarData: nextAvatar,
      clearAvatar: clearAvatar || nextAvatar == null,
    );

    state = state.copyWith(
      user: optimisticUser,
      isUpdatingAvatar: true,
      clearError: true,
    );

    try {
      final updated = await _repo.updateAvatar(
        currentUser: currentUser,
        avatarData: nextAvatar,
        clearAvatar: clearAvatar,
      );
      state = state.copyWith(
        user: updated,
        isUpdatingAvatar: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        user: currentUser,
        isUpdatingAvatar: false,
        errorMessage: DioClient.parseErrorMessage(e),
      );
      return false;
    }
  }

  Future<bool> updateDisplayName(String displayName) async {
    final currentUser = state.user;
    final cleanName = displayName.trim();
    if (currentUser == null || cleanName.isEmpty) return false;

    state = state.copyWith(
      user: currentUser.copyWith(displayName: cleanName),
      clearError: true,
    );

    try {
      final updated = await _repo.updateDisplayName(
        currentUser: currentUser,
        displayName: cleanName,
      );
      state = state.copyWith(user: updated);
      return true;
    } catch (e) {
      state = state.copyWith(
        user: currentUser,
        errorMessage: DioClient.parseErrorMessage(e),
      );
      return false;
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _repo.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return null;
    } catch (e) {
      return DioClient.parseErrorMessage(e);
    }
  }

  Future<Map<String, dynamic>?> fetchServerExport() {
    return _repo.fetchServerExport();
  }

  Future<void> logout() async {
    await _repo.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void updatePointsAndLevel({required int totalPoints, required int level}) {
    final currentUser = state.user;
    if (currentUser != null) {
      state = state.copyWith(
        user: currentUser.copyWith(totalPoints: totalPoints, level: level),
      );
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
