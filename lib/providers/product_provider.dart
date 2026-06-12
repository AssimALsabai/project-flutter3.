import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/product.dart';
import '../core/utils/storage_helper.dart';

/// Represents the current data-fetching state of products.
enum ProductStatus { initial, loading, loaded, error }

class ProductProvider with ChangeNotifier {
  List<Product> _products = [];
  ProductStatus _status = ProductStatus.initial;
  String? _errorMessage;
  bool _isOfflineMode = false;
  DateTime? _lastFetchTime;

  // ── Public Getters ──────────────────────────────────────────────────────
  List<Product> get products => _products;
  ProductStatus get status => _status;
  bool get isLoading => _status == ProductStatus.loading;
  String? get error => _errorMessage;
  bool get isOfflineMode => _isOfflineMode;
  DateTime? get lastFetchTime => _lastFetchTime;

  // ── Cache file name ─────────────────────────────────────────────────────
  static const String _cacheFileName = 'products_cache.json';

  // ── Arabic homeware catalogue ───────────────────────────────────────────
  // Used to overlay Arabic names & curated images onto raw API products.
  static const List<Map<String, dynamic>> _arabicHomeTools = [
    {
      'name': 'طقم أواني طهي جرانيت 10 قطع',
      'price': 249.99,
      'image_url':
          'https://images.unsplash.com/photo-1584269600464-37b1b58a9fe7?w=500&auto=format&fit=crop&q=60',
      'description': 'طقم أواني جرانيت فاخر مكون من 10 قطع مناسب لجميع أنواع الطهي.',
      'category': 'أواني الطبخ',
    },
    {
      'name': 'خلاط كهربائي متعدد الاستخدامات 1500 واط',
      'price': 89.99,
      'image_url':
          'https://images.unsplash.com/photo-1578643463396-0997cb5328c1?w=500&auto=format&fit=crop&q=60',
      'description': 'خلاط كهربائي قوي بسرعات متعددة وسعة كبيرة.',
      'category': 'أجهزة المطبخ',
    },
    {
      'name': 'مكنسة كهربائية ذكية روبوت',
      'price': 199.99,
      'image_url':
          'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?w=500&auto=format&fit=crop&q=60',
      'description': 'مكنسة ذكية تعمل بالتحكم عن بعد مع خاصية التنظيف التلقائي.',
      'category': 'أجهزة التنظيف',
    },
    {
      'name': 'صانعة القهوة والإسبريسو الاحترافية',
      'price': 149.99,
      'image_url':
          'https://images.unsplash.com/photo-1517701604599-bb29b565090c?w=500&auto=format&fit=crop&q=60',
      'description': 'ماكينة قهوة احترافية بضغط 15 بار وتبخير حليب مدمج.',
      'category': 'أجهزة المطبخ',
    },
    {
      'name': 'شواية كهربائية غير لاصقة مزدوجة',
      'price': 79.99,
      'image_url':
          'https://images.unsplash.com/photo-1585238342024-78d387f4a707?w=500&auto=format&fit=crop&q=60',
      'description': 'شواية كهربائية بسطح مزدوج غير لاصق وتوزيع حرارة متساوٍ.',
      'category': 'أجهزة المطبخ',
    },
    {
      'name': 'طقم سكاكين مطبخ حادة 6 قطع',
      'price': 39.99,
      'image_url':
          'https://images.unsplash.com/photo-1593642532842-98d0fd5ebc1a?w=500&auto=format&fit=crop&q=60',
      'description': 'طقم سكاكين ستانلس ستيل بمقبض مريح مكون من 6 قطع.',
      'category': 'أدوات المطبخ',
    },
    {
      'name': 'غلاية مياه كهربائية زجاجية 1.8 لتر',
      'price': 29.99,
      'image_url':
          'https://images.unsplash.com/photo-1594212699903-ec8a3eca50f5?w=500&auto=format&fit=crop&q=60',
      'description': 'غلاية زجاجية أنيقة بسعة 1.8 لتر مع إطفاء تلقائي.',
      'category': 'أجهزة المطبخ',
    },
    {
      'name': 'ميزان مطبخ رقمي عالي الدقة',
      'price': 14.99,
      'image_url':
          'https://images.unsplash.com/photo-1603796846097-bee99e4a60c9?w=500&auto=format&fit=crop&q=60',
      'description': 'ميزان رقمي دقيق يقيس حتى 5 كجم بشاشة LCD واضحة.',
      'category': 'أدوات المطبخ',
    },
  ];

  // ══════════════════════════════════════════════════════════════════════════
  //  MAIN FETCH — Cache-First Strategy
  // ══════════════════════════════════════════════════════════════════════════

  /// Fetches products from the remote API.
  ///
  /// **Cache-First strategy:**
  /// 1. On success → save response to local JSON cache.
  /// 2. On failure → load last saved cache and flag offline mode.
  ///
  /// [showLoading] controls whether the UI should show a spinner. Set to
  /// `false` for background refreshes like pull-to-refresh.
  Future<void> fetchProducts({bool showLoading = true}) async {
    if (showLoading) {
      _status = ProductStatus.loading;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      // ── Remote HTTP GET ───────────────────────────────────────────────
      final response = await http
          .get(Uri.parse(
              'https://dummyjson.com/products/category/home-decoration'))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> apiProducts = data['products'] ?? [];

        // Map API results to Arabic homeware catalogue
        List<Product> loadedProducts = [];
        for (int i = 0; i < apiProducts.length; i++) {
          final item = apiProducts[i];
          final arabicTool = _arabicHomeTools[i % _arabicHomeTools.length];
          loadedProducts.add(
            Product(
              id: item['id'].toString(),
              name: arabicTool['name'] as String,
              price: (arabicTool['price'] as num).toDouble(),
              imageUrl: arabicTool['image_url'] as String,
              description: arabicTool['description'] as String?,
              category: arabicTool['category'] as String?,
            ),
          );
        }

        // Fallback if API returned 0 products
        if (loadedProducts.isEmpty) {
          loadedProducts = _buildFallbackProducts();
        }

        _products = loadedProducts;
        _isOfflineMode = false;
        _errorMessage = null;
        _lastFetchTime = DateTime.now();
        _status = ProductStatus.loaded;

        // ── Persist to cache ──────────────────────────────────────────
        await _saveCacheToFile(_products);
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('⚠ Fetch products error → loading cache: $e');
      await _loadFromCache();
    } finally {
      if (_status == ProductStatus.loading) {
        _status = _products.isNotEmpty
            ? ProductStatus.loaded
            : ProductStatus.error;
      }
      notifyListeners();
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  //  CACHE HELPERS
  // ══════════════════════════════════════════════════════════════════════════

  /// Saves the given product list as a JSON array to the local cache file.
  Future<void> _saveCacheToFile(List<Product> products) async {
    try {
      final String encoded =
          json.encode(products.map((p) => p.toJson()).toList());
      await StorageHelper.saveText(_cacheFileName, encoded);
      debugPrint('✅ Products cache saved (${products.length} items)');
    } catch (e) {
      debugPrint('Error saving products cache: $e');
    }
  }

  /// Attempts to load products from the local cache file.
  /// Sets [_isOfflineMode] to true and [_errorMessage] appropriately.
  Future<void> _loadFromCache() async {
    final cachedData = await StorageHelper.readText(_cacheFileName);
    if (cachedData != null && cachedData.isNotEmpty) {
      try {
        final List<dynamic> decodedList = json.decode(cachedData);
        _products =
            decodedList.map((item) => Product.fromJson(item)).toList();
        _isOfflineMode = true;
        _errorMessage = null;
        _status = ProductStatus.loaded;
      } catch (cacheError) {
        debugPrint('Error parsing cache: $cacheError');
        _errorMessage =
            'خطأ في تحميل البيانات المحفوظة. يرجى الاتصال بالإنترنت.';
        _status = ProductStatus.error;
      }
    } else {
      _errorMessage =
          'تعذر الاتصال بالخادم، ولا توجد منتجات محفوظة مؤقتاً.';
      _status = ProductStatus.error;
    }
  }

  /// Builds fallback products from the static Arabic catalogue (used when
  /// the API returns an empty list).
  List<Product> _buildFallbackProducts() {
    return _arabicHomeTools.asMap().entries.map((entry) {
      return Product(
        id: (entry.key + 1).toString(),
        name: entry.value['name'] as String,
        price: (entry.value['price'] as num).toDouble(),
        imageUrl: entry.value['image_url'] as String,
        description: entry.value['description'] as String?,
        category: entry.value['category'] as String?,
      );
    }).toList();
  }

  /// Manually clear the cached data (useful for debugging / settings).
  Future<void> clearCache() async {
    await StorageHelper.saveText(_cacheFileName, '[]');
    debugPrint('🗑 Products cache cleared');
  }
}
