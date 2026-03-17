import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

class HistoryProvider extends ChangeNotifier {
  static const String _boxName = 'web_history';
  Box? _box;

  bool get isReady => _box != null && _box!.isOpen;

  Future<void> init() async {
    _box ??= await Hive.openBox(_boxName);
    notifyListeners();
  }

  Future<void> save(String url) async {
    if (url.isEmpty) return;
    if (!isReady) await init();

    final entry = {
      "url": url,
      "time": DateTime.now().millisecondsSinceEpoch,
    };

    await _box!.add(entry);

    // keep only last 5000 entries
    if (_box!.length > 5000) {
      await _box!.deleteAt(0);
    }

    notifyListeners();
  }

  List<Map> getAll() {
    if (!isReady) return [];

    final items = _box!.values
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    items.sort((a, b) => b["time"].compareTo(a["time"]));

    return items;
  }

  Future<void> deleteAt(int index) async {
    if (!isReady) return;
    await _box!.deleteAt(index);
    notifyListeners();
  }

  Future<void> clear() async {
    if (!isReady) return;
    await _box!.clear();
    notifyListeners();
  }
}
