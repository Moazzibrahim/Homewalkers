// lib/core/permissions/app_permissions.dart
import 'package:shared_preferences/shared_preferences.dart';

enum AppRole { admin, manager, teamLeader, sales, marketer, unknown }

AppRole roleFromString(String? r) {
  switch (r) {
    case 'Admin':
      return AppRole.admin;
    case 'Manager':
      return AppRole.manager;
    case 'Team Leader': // بمسافة، زي ما بتتخزن وقت اللوجن
      return AppRole.teamLeader;
    case 'Sales':
      return AppRole.sales;
    case 'Marketer':
      return AppRole.marketer;
    default:
      return AppRole.unknown;
  }
}

class AppPermissions {
  final AppRole role;
  const AppPermissions(this.role);

  static Future<AppPermissions> load() async {
    final p = await SharedPreferences.getInstance();
    return AppPermissions(roleFromString(p.getString('role')));
  }

  /// الداشبورد الكامل: overview + stage-delay + sales-board + sales/:id
  bool get canSeeAnalytics =>
      role == AppRole.admin || role == AppRole.manager;

  /// response-report بس
  bool get canSeeResponseReport =>
      canSeeAnalytics || role == AppRole.marketer;
}