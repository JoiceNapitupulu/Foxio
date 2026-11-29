import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/dio_client.dart';
import '../models/habit_model.dart';
import '../models/sync_models.dart';
import '../models/todo_model.dart';

class SyncRemoteDataSource {
  final DioClient _client;

  SyncRemoteDataSource(this._client);

  Future<SyncPullResponseModel> syncBatch({
    DateTime? lastSyncedAt,
    required List<TodoModel> todos,
    required List<HabitModel> habits,
    required List<HabitLogSyncModel> habitLogs,
  }) async {
    try {
      final response = await _client.dio.post(
        ApiConstants.sync,
        data: {
          'lastSyncedAt': lastSyncedAt?.toUtc().toIso8601String(),
          'todos': todos.map((t) => t.toJson()).toList(),
          'habits': habits.map((h) => h.toJson()).toList(),
          'habitLogs': habitLogs.map((l) => l.toJson()).toList(),
        },
      );
      return SyncPullResponseModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final syncRemoteDataSourceProvider = Provider<SyncRemoteDataSource>((ref) {
  final client = ref.watch(dioClientProvider);
  return SyncRemoteDataSource(client);
});
