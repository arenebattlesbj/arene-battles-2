import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../data/feed_repository.dart';

final feedRepositoryProvider = Provider<FeedRepository>(
  (ref) => FakeFeedRepository(),
);

final feedControllerProvider = ChangeNotifierProvider<FeedController>(
  (ref) => FeedController(ref.watch(feedRepositoryProvider)),
);

class FeedState {
  const FeedState({
    this.items = const [],
    this.nextCursor,
    this.hasMore = true,
    this.isLoading = false,
    this.isRefreshing = false,
    this.error,
    this.hasNewContent = false,
  });

  final List<FeedEntry> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoading;
  final bool isRefreshing;
  final String? error;
  final bool hasNewContent;

  FeedState copyWith({
    List<FeedEntry>? items,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? hasMore,
    bool? isLoading,
    bool? isRefreshing,
    String? error,
    bool clearError = false,
    bool? hasNewContent,
  }) => FeedState(
    items: items ?? this.items,
    nextCursor: clearNextCursor ? null : nextCursor ?? this.nextCursor,
    hasMore: hasMore ?? this.hasMore,
    isLoading: isLoading ?? this.isLoading,
    isRefreshing: isRefreshing ?? this.isRefreshing,
    error: clearError ? null : error ?? this.error,
    hasNewContent: hasNewContent ?? this.hasNewContent,
  );
}

class FeedController extends ChangeNotifier {
  FeedController(this._repository);

  final FeedRepository _repository;
  FeedState _state = const FeedState();
  var _initialized = false;
  var _requestVersion = 0;

  FeedState get state => _state;

  Future<void> initialize() async {
    if (_initialized && _state.items.isNotEmpty) return;
    _initialized = true;
    await loadNext();
  }

  Future<void> loadNext() async {
    if (_state.isLoading || _state.isRefreshing || !_state.hasMore) return;
    final requestVersion = _requestVersion;
    _setState(_state.copyWith(isLoading: true, clearError: true));

    try {
      final page = await _repository.page(_state.nextCursor);
      if (requestVersion != _requestVersion) return;
      final existingIds = _state.items.map((item) => item.id).toSet();
      final appended = [
        ..._state.items,
        for (final item in page.items)
          if (existingIds.add(item.id)) item,
      ];
      _setState(
        _state.copyWith(
          items: List.unmodifiable(appended),
          nextCursor: page.nextCursor,
          clearNextCursor: page.nextCursor == null,
          hasMore: page.nextCursor != null,
          isLoading: false,
          clearError: true,
        ),
      );
    } on FeedRepositoryException catch (error) {
      if (requestVersion != _requestVersion) return;
      _setState(_state.copyWith(isLoading: false, error: error.toString()));
    }
  }

  Future<void> refresh() async {
    if (_state.isRefreshing) return;
    final requestVersion = ++_requestVersion;
    _setState(
      _state.copyWith(
        isRefreshing: true,
        isLoading: false,
        clearError: true,
        hasNewContent: false,
      ),
    );

    try {
      final page = await _repository.page(null);
      if (requestVersion != _requestVersion) return;
      _setState(
        FeedState(
          items: List.unmodifiable(page.items),
          nextCursor: page.nextCursor,
          hasMore: page.nextCursor != null,
          hasNewContent: false,
        ),
      );
    } on FeedRepositoryException catch (error) {
      if (requestVersion != _requestVersion) return;
      _setState(_state.copyWith(isRefreshing: false, error: error.toString()));
    }
  }

  void notifyNewContent() {
    if (_state.items.isEmpty || _state.hasNewContent) return;
    _setState(_state.copyWith(hasNewContent: true));
  }

  void _setState(FeedState value) {
    _state = value;
    notifyListeners();
  }
}
