import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Local data source for persisting read flags.
abstract class NoticeLocalDataSource {
  Future<Map<String, bool>> getReadFlags();
  Future<void> saveReadFlags(Map<String, bool> flags);
  Future<void> clearReadFlags();
}

/// SharedPreferences implementation of local data source.
class NoticeLocalDataSourceImpl implements NoticeLocalDataSource {
  static const _key = 'notice_read_flags';

  final SharedPreferences prefs;

  NoticeLocalDataSourceImpl(this.prefs);

  @override
  Future<Map<String, bool>> getReadFlags() async {
    try {
      final jsonString = prefs.getString(_key);
      if (jsonString == null || jsonString.isEmpty) return {};

      final Map<String, dynamic> map =
          jsonDecode(jsonString) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, v as bool));
    } catch (_) {
      return {};
    }
  }

  @override
  Future<void> saveReadFlags(Map<String, bool> flags) async {
    try {
      await prefs.setString('notice_read_flags', jsonEncode(flags));
    } catch (e) {
      throw Exception('Failed to save read flags: $e');
    }
  }

  @override
  Future<void> clearReadFlags() async {
    try {
      await prefs.remove('notice_read_flags');
    } catch (e) {
      throw Exception('Failed to clear read flags: $e');
    }
  }
}
