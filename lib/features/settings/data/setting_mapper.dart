import '../../../core/database/app_database.dart';
import '../domain/app_setting.dart';

extension AppSettingRowMapper on AppSettingRow {
  AppSetting toDomain() {
    return AppSetting(id: id, key: key, value: value);
  }
}
