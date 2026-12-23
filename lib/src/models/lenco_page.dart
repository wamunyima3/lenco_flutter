import 'package:collection/collection.dart';
import 'package:lenco_flutter/src/utils/json_reader.dart';

/// One page of results. Use it like any other list.
class LencoPage<T> extends UnmodifiableListView<T> {
  /// Creates a page from its items and Lenco's `meta` object.
  LencoPage(Iterable<T> items, {Map<String, dynamic>? meta})
    : this._(items.toList(), JsonReader(meta ?? const {}, 'Page'));

  LencoPage._(List<T> super.items, JsonReader meta)
    : total = meta.integer('total', fallback: items.length),
      pageCount = meta.integer('pageCount', fallback: 1),
      perPage = meta.integer('perPage', fallback: items.length),
      currentPage = meta.integer('currentPage', fallback: 1);

  /// Number of items across all pages.
  final int total;

  /// Number of pages.
  final int pageCount;

  /// Maximum number of items on a page.
  final int perPage;

  /// Number of this page, starting at 1.
  final int currentPage;

  /// Whether another page follows.
  bool get hasNextPage => currentPage < pageCount;

  /// Reads every page in turn.
  ///
  /// ```dart
  /// final all = LencoPage.all(
  ///   (page) => lenco.collections.getCollections(page: page),
  /// );
  /// await for (final collection in all) { ... }
  /// ```
  static Stream<T> all<T>(
    Future<LencoPage<T>> Function(int page) fetch,
  ) async* {
    for (var number = 1; ; number++) {
      final page = await fetch(number);
      yield* Stream.fromIterable(page);
      if (page.isEmpty || !page.hasNextPage) return;
    }
  }
}
