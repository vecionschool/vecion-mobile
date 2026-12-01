import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/api/api_client.dart';
import '../../../core/sessions/sessions_repository.dart';
import '../../student/home/data/student_home_models.dart' show kWeekdayOrder;
import 'home_models.dart';

class HomeRepository {
  final ApiClient _client;
  HomeRepository(this._client);

  Future<List<SchedulePeriod>> getTodaySchedule() async {
    final json = await _client.get<List<dynamic>>('/teachers/me/schedule');
    return json.map((e) => SchedulePeriod.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<SchedulePeriod>> getScheduleForDay(String dayOfWeek) async {
    final json = await _client.get<List<dynamic>>('/teachers/me/schedule', query: {'dayOfWeek': dayOfWeek});
    return json.map((e) => SchedulePeriod.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// The whole week's schedule, keyed by weekday — used by Home's Week view.
  Future<Map<String, List<SchedulePeriod>>> getWeekSchedule() async {
    final results = await Future.wait(kWeekdayOrder.map(getScheduleForDay));
    return {for (var i = 0; i < kWeekdayOrder.length; i++) kWeekdayOrder[i]: results[i]};
  }

  Future<DashboardStats> getDashboardStats() async {
    final json = await _client.get<Map<String, dynamic>>('/teachers/me/dashboard-stats');
    return DashboardStats.fromJson(json);
  }

  Future<List<Announcement>> getAnnouncements() async {
    final json = await _client.get<List<dynamic>>('/communication/announcements');
    return json.map((e) => Announcement.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// The teacher's homeroom class name (if any) — shown as a small label
  /// under "Today's Classes"; a teacher with no homeroom just gets null.
  Future<String?> getHomeroomClassName() async {
    final json = await _client.get<List<dynamic>>('/teachers/me/classes');
    if (json.isEmpty) return null;
    return (json.first as Map<String, dynamic>)['name'] as String?;
  }

  Future<ClockStatus> getClockStatus() async {
    final json = await _client.get<Map<String, dynamic>>('/staff/me/clock-status');
    return ClockStatus.fromJson(json);
  }

  Future<ClockStatus> clockIn({required double latitude, required double longitude}) async {
    final json = await _client.post<Map<String, dynamic>>(
      '/staff/me/clock-in',
      body: {'latitude': latitude, 'longitude': longitude},
    );
    return ClockStatus.fromJson(json);
  }

  Future<ClockStatus> clockOut() async {
    final json = await _client.post<Map<String, dynamic>>('/staff/me/clock-out');
    return ClockStatus.fromJson(json);
  }

  Future<HomeDashboard> getDashboard(SessionsRepository sessionsRepository) async {
    final results = await Future.wait([
      getTodaySchedule(),
      getDashboardStats(),
      getAnnouncements(),
      getClockStatus(),
    ]);
    final currentTerm = await sessionsRepository.getCurrentTerm();
    final homeroomClassName = await getHomeroomClassName();
    return HomeDashboard(
      todaySchedule: results[0] as List<SchedulePeriod>,
      stats: results[1] as DashboardStats,
      announcements: (results[2] as List<Announcement>).take(3).toList(),
      clockStatus: results[3] as ClockStatus,
      currentTerm: currentTerm,
      homeroomClassName: homeroomClassName,
    );
  }
}

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  return HomeRepository(ref.watch(apiClientProvider));
});

final homeDashboardProvider = FutureProvider.autoDispose<HomeDashboard>((ref) {
  return ref.watch(homeRepositoryProvider).getDashboard(ref.watch(sessionsRepositoryProvider));
});

/// Standalone, for screens that only need the homeroom label (e.g. Classes'
/// "Today's Classes" header) without the rest of the Home dashboard.
final homeroomClassNameProvider = FutureProvider.autoDispose<String?>((ref) {
  return ref.watch(homeRepositoryProvider).getHomeroomClassName();
});

final weekScheduleProvider = FutureProvider.autoDispose<Map<String, List<SchedulePeriod>>>((ref) {
  return ref.watch(homeRepositoryProvider).getWeekSchedule();
});

/// Home's Today/Week toggle — true shows today's schedule, false the full week.
final homeShowingTodayProvider = StateProvider<bool>((ref) => true);
