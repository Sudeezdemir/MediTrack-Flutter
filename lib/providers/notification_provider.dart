import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationProvider extends ChangeNotifier {
  bool notificationsEnabled = true;
  bool reminderSound = true;
  bool darkTheme = false;
  String userName = 'Kullanıcı';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
    reminderSound = prefs.getBool('reminder_sound') ?? true;
    darkTheme = prefs.getBool('dark_theme') ?? false;
    userName = prefs.getString('user_name') ?? 'Kullanıcı';
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool value) async {
    notificationsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);
    notifyListeners();
  }

  Future<void> setReminderSound(bool value) async {
    reminderSound = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('reminder_sound', value);
    notifyListeners();
  }

  Future<void> setDarkTheme(bool value) async {
    darkTheme = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_theme', value);
    notifyListeners();
  }

  Future<void> setUserName(String value) async {
    userName = value.trim().isEmpty ? 'Kullanıcı' : value.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', userName);
    notifyListeners();
  }
}
