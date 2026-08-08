import 'package:shared_preferences/shared_preferences.dart';

abstract class FavoritePairsStorage {
  Future<Set<String>> read();

  Future<void> write(Set<String> symbols);
}

class FavoritePairsStorageImpl implements FavoritePairsStorage {
  FavoritePairsStorageImpl(this._preferences);

  static const _favoritesKey = 'favorite_pairs';

  final SharedPreferences _preferences;

  @override
  Future<Set<String>> read() async {
    final stored = _preferences.getStringList(_favoritesKey) ?? <String>[];
    return stored.toSet();
  }

  @override
  Future<void> write(Set<String> symbols) async {
    await _preferences.setStringList(_favoritesKey, symbols.toList()..sort());
  }
}
