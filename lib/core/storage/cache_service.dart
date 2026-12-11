import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive/hive.dart';

class CacheService {
  CacheService(this._box);
  final Box<String> _box;

  Future<bool> isOnline() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }

  Future<void> cache(String key, dynamic data) async {
    await _box.put(key, jsonEncode(data));
  }

  dynamic getCached(String key) {
    final value = _box.get(key);
    if (value == null) return null;
    return jsonDecode(value);
  }
}
