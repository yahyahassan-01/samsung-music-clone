import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../ui/common/sort_sheet.dart';
import 'library_repository.dart';

enum WidgetAppearance { automatic, light, dark }

class AppSettings extends ChangeNotifier {
  static const version = '1.0.0';
  static const tabNames = ['Tracks', 'Albums', 'Artists', 'Playlists', 'Folders'];
  static const accents = [
    Color(0xFF6C5CE7),
    Color(0xFF1E88E5),
    Color(0xFF00897B),
    Color(0xFF43A047),
    Color(0xFFF4511E),
    Color(0xFFD81B60),
  ];

  ThemeMode themeMode = ThemeMode.system;
  bool followArtwork = false;
  int accent = 0;
  List<int> order = [0, 1, 2, 3, 4];
  Set<int> hidden = {};
  int startTab = 0;
  List<SortOrder> sorts = List.filled(5, const SortOrder());
  bool miniProgress = true;
  int sleepMinutes = 30;
  WidgetAppearance widgetAppearance = WidgetAppearance.automatic;
  bool widgetTransparent = false;
  bool widgetProgress = true;
  late SharedPreferences _prefs;

  List<int> get tabs => order.where((t) => !hidden.contains(t)).toList();

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs.getString('settings');
    if (saved == null) return;
    try {
      final j = jsonDecode(saved) as Map<String, dynamic>;
      themeMode = ThemeMode.values[j['theme'] as int];
      followArtwork = j['follow'] as bool;
      accent = j['accent'] as int;
      order = List<int>.from(j['order'] as List);
      hidden = Set<int>.from(j['hidden'] as List);
      startTab = j['start'] as int;
      sorts = [for (final s in j['sorts'] as List) SortOrder(TrackSort.values[s[0] as int], s[1] as bool)];
      miniProgress = j['miniProgress'] as bool;
      sleepMinutes = j['sleep'] as int;
      widgetAppearance = WidgetAppearance.values[j['widgetAppearance'] as int? ?? 0];
      widgetTransparent = j['widgetTransparent'] as bool;
      widgetProgress = j['widgetProgress'] as bool;
    } catch (_) {
      await _prefs.remove('settings');
    }
  }

  Future<void> update(VoidCallback change) async {
    change();
    notifyListeners();
    await _prefs.setString(
        'settings',
        jsonEncode({
          'theme': themeMode.index,
          'follow': followArtwork,
          'accent': accent,
          'order': order,
          'hidden': hidden.toList(),
          'start': startTab,
          'sorts': [for (final s in sorts) [s.by.index, s.ascending]],
          'miniProgress': miniProgress,
          'sleep': sleepMinutes,
          'widgetAppearance': widgetAppearance.index,
          'widgetTransparent': widgetTransparent,
          'widgetProgress': widgetProgress,
        }));
  }
}
