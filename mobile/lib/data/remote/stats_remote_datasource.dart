import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_constants.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/dio_client.dart';
import '../models/stats_models.dart';

class StatsRemoteDataSource {
  final DioClient _client;

  StatsRemoteDataSource(this._client);

  Future<StatsOverviewModel> getOverview() async {
    try {
      final response = await _client.dio.get(ApiConstants.statsOverview);
      return StatsOverviewModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<WeeklyStatsModel> getWeeklyStats() async {
    try {
      final response = await _client.dio.get(ApiConstants.statsWeekly);
      return WeeklyStatsModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final statsRemoteDataSourceProvider = Provider<StatsRemoteDataSource>((ref) {
  final client = ref.watch(dioClientProvider);
  return StatsRemoteDataSource(client);
});
