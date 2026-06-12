import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/product.dart';
import '../core/utils/storage_helper.dart';

/// Manages the user's favorites list with persistent local JSON storage.
///
/// On construction, automatically loads any previously-saved favorites from
/// the local file system. If the file doesn't exist yet, it gracefully
/// returns an empty list.
class FavoritesProvider extends ChangeNotifier {
  final List<Product> _favorites = [];
  bool _isLoaded = false;

  // ── Cache file name ─────────────────────────────────────────────────────
  static const String _favoritesFileName = 'favorites.json';

  // ── Public Getters ──────────────────────────────────────────────────────
  List<Product> get favorites => List.unmodifiable(_favorites);
  int get count => _favorites.length;
  bool get isLoaded => _isLoaded;

  FavoritesProvider() {
    loadFavorites();
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  LOAD — Read local JSON file on app startup
  // ══════════════════════════════════════════════════════════════════════════

  /// Reads the local JSON file and populates the favorites list.
  /// If the file doesn't exist yet, returns an empty list gracefully.
  Future<void> loadFavorites() async {
    try {
      final jsonString = await StorageHelper.readText(_favoritesFileName);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> decodedList = json.decode(jsonString);
        _favorites.clear();
        _favorites.addAll(
          decodedList.map((item) => Product.fromJson(item)).toList(),
        );
      }
    } catch (e) {
      debugPrint('Error loading favorites from file: $e');
      // Graceful handling: defaults to empty list — no crash
    } finally {
      _isLoaded = true;
      notifyListeners();
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  SAVE — Persist favorites to local JSON file
  // ══════════════════════════════════════════════════════════════════════════

  /// Stores only essential data: id, name, price, and image_url
  /// (plus any optional fields present in toJson).
  Future<void> _saveFavorites() async {
    try {
      final String encodedData = json.encode(
        _favorites.map((p) => p.toJson()).toList(),
      );
      await StorageHelper.saveText(_favoritesFileName, encodedData);
      debugPrint('💾 Favorites saved (${_favorites.length} items)');
    } catch (e) {
      debugPrint('Error saving favorites: $e');
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  PUBLIC API
  // ══════════════════════════════════════════════════════════════════════════

  /// Returns `true` if the product with the given [productId] is in favorites.
  bool isFavorite(String productId) {
    return _favorites.any((p) => p.id == productId);
  }

  /// Toggles the favorite status of a product.
  /// If the product is already a favorite, it is removed; otherwise, it is added.
  /// The change is immediately persisted to the local JSON file.
  void toggleFavorite(Product product) {
    final index = _favorites.indexWhere((p) => p.id == product.id);
    if (index >= 0) {
      _favorites.removeAt(index);
    } else {
      _favorites.add(product);
    }
    notifyListeners();
    _saveFavorites(); // Fire-and-forget persistence
  }

  /// Removes a product from favorites by its [productId].
  void removeFromFavorites(String productId) {
    _favorites.removeWhere((p) => p.id == productId);
    notifyListeners();
    _saveFavorites();
  }

  /// Clears all favorites and persists the empty state.
  void clearAllFavorites() {
    _favorites.clear();
    notifyListeners();
    _saveFavorites();
  }
}
