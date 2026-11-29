import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/dio_client.dart';
import '../../domain/entities/habit_entity.dart';
import '../models/habit_model.dart';

class HabitRemoteDataSource {
  final DioClient _client;

  HabitRemoteDataSource(this._client);

  Future<List<HabitModel>> getHabits() async {
    try {
      final response = await _client.dio.get(ApiConstants.habits);
      final rawList = response.data as List<dynamic>;
      return rawList
          .map(
            (e) => HabitModel.fromJson(
              Map<String, dynamic>.from(e as Map),
              isSyncedOverride: true,
            ),
          )
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<HabitModel> createHabit({
    required String id,
    required String title,
    required HabitFrequency frequency,
  }) async {
    try {
      final response = await _client.dio.post(
        ApiConstants.habits,
        data: {
          'id': id,
          'title': title.trim(),
          'frequency': frequency.apiValue,
        },
      );
      return HabitModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
        isSyncedOverride: true,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<HabitModel> updateHabit({
    required String id,
    required String title,
    required HabitFrequency frequency,
  }) async {
    try {
      final response = await _client.dio.put(
        ApiConstants.habitById(id),
        data: {
          'title': title.trim(),
          'frequency': frequency.apiValue,
        },
      );
      return HabitModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
        isSyncedOverride: true,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<LogHabitResponseModel> logHabitToday({
    required String id,
    required bool isCompleted,
  }) async {
    try {
      final response = await _client.dio.post(
        ApiConstants.habitLog(id),
        data: {'isCompleted': isCompleted},
      );
      return LogHabitResponseModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteHabit(String id) async {
    try {
      await _client.dio.delete(ApiConstants.habitById(id));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final habitRemoteDataSourceProvider = Provider<HabitRemoteDataSource>((ref) {
  final client = ref.watch(dioClientProvider);
  return HabitRemoteDataSource(client);
});
