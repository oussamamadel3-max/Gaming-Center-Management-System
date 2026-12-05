/// One page of a list endpoint. The server cuts the page in SQL.
class PagedList<T> {
  const PagedList({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasNextPage,
  });

  final List<T> items;
  final int page;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasNextPage;

  static PagedList<T> parse<T>(
    Object? json,
    T Function(Map<String, dynamic> json) item,
  ) {
    if (json is! Map) {
      return PagedList<T>(
        items: const [],
        page: 1,
        pageSize: 20,
        totalCount: 0,
        totalPages: 0,
        hasNextPage: false,
      );
    }
    final map = json.cast<String, dynamic>();
    final raw = map['items'];
    final items = raw is List
        ? raw
              .whereType<Map>()
              .map((row) => item(row.cast<String, dynamic>()))
              .toList()
        : <T>[];
    return PagedList<T>(
      items: items,
      page: (map['page'] as num?)?.toInt() ?? 1,
      pageSize: (map['pageSize'] as num?)?.toInt() ?? 20,
      totalCount: (map['totalCount'] as num?)?.toInt() ?? items.length,
      totalPages: (map['totalPages'] as num?)?.toInt() ?? 0,
      hasNextPage: map['hasNextPage'] == true,
    );
  }
}
