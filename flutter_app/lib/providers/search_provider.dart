import 'dart:async';
import 'package:flutter/material.dart';
import '../models/search_result_model.dart';
import '../services/api_service.dart';

class SearchProvider with ChangeNotifier {
  final ApiService _api = ApiService();

  List<SearchResult> _searchResults = [];
  List<SearchResult> get searchResults => _searchResults;

  List<String> _recentSearches = [];
  List<String> get recentSearches => _recentSearches;

  final List<String> _trendingSearches = [
    "Electronics",
    "Robotics",
    "IoT",
    "Arduino",
    "Sensors",
  ];
  List<String> get trendingSearches => _trendingSearches;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _query = "";
  String get query => _query;

  Timer? _debounce;

  void updateQuery(String query) {
    _query = query;
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.isNotEmpty) {
        search(query);
      } else {
        _searchResults = [];
        notifyListeners();
      }
    });
  }

  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _searchResults = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final rows = await _api.searchCatalog(trimmed);
      final List<SearchResult> allResults = [];

      for (final row in rows) {
        final type = row['type'] == 'course'
            ? SearchResultType.course
            : SearchResultType.product;
        allResults.add(SearchResult.fromJson(row, type));
      }

      _searchResults = allResults;

      if (!_recentSearches.contains(trimmed)) {
        _recentSearches.insert(0, trimmed);
        if (_recentSearches.length > 10) _recentSearches.removeLast();
      }
    } catch (e) {
      debugPrint("Search error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearHistory() {
    _recentSearches = [];
    notifyListeners();
  }

  void removeSearchHistoryItem(String item) {
    _recentSearches.remove(item);
    notifyListeners();
  }
}
