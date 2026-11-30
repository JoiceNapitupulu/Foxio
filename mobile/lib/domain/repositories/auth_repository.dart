import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<UserEntity> login({
    required String email,
    required String password,
  });

  Future<UserEntity> register({
    required String email,
    required String password,
    required String displayName,
  });

  Future<UserEntity?> restoreSession();

  Future<UserEntity> updateAvatar({
    required UserEntity currentUser,
    String? avatarData,
    bool clearAvatar = false,
  });

  Future<UserEntity> updateDisplayName({
    required UserEntity currentUser,
    required String displayName,
  });

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<Map<String, dynamic>?> fetchServerExport();

  Future<UserEntity> enterLocalOnlyMode({String displayName = 'Fox Friend'});

  bool isLocalOnlyMode();

  Future<void> logout();
}
