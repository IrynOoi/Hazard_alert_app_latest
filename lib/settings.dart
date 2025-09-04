//settings.dart
import 'package:shared_preferences/shared_preferences.dart';

class Settings {
  static Map<String, num> defaults = {
    'maxRadius': 50,
    'minMag': 1.0,
    'daysAgo': 1.0,
  };

  static Future<int> getInt(String name) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    int? ret = prefs.getInt(name);

    if (ret != null) {
      return ret;
    }

    return defaults[name]!.toInt();
  }

  static Future<double> getDouble(String name) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    double? ret = prefs.getDouble(name);

    if (ret != null) {
      return ret;
    }

    return defaults[name]!.toDouble();
  }

  static Future<void> setInt(String name, int value) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(name, value);
  }

  static Future<void> setDouble(String name, double value) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(name, value);
  }
}
