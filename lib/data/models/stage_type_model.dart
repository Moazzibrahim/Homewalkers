class StageTypeResponse {
  final num? results;
  final Pagination? pagination;
  final List<StageDatam>? data;

  StageTypeResponse({this.results, this.pagination, this.data});

  factory StageTypeResponse.fromJson(Map<String, dynamic> json) {
    return StageTypeResponse(
      results: json['results'] as num?,
      pagination:
          json['pagination'] != null
              ? Pagination.fromJson(json['pagination'])
              : null,
      data:
          (json['data'] as List<dynamic>?)
              ?.map((item) => StageDatam.fromJson(item))
              .toList(),
    );
  }

  /// كل الأسباب من كل الأنواع بدون تكرار (لفلتر الليدز)
  List<String> get allReasons =>
      <String>{
        for (final type in data ?? <StageDatam>[]) ...type.reasons,
      }.toList();
}

class Pagination {
  final num? currentPage;
  final num? limit;
  final num? numberOfPages;

  Pagination({this.currentPage, this.limit, this.numberOfPages});

  factory Pagination.fromJson(Map<String, dynamic> json) {
    return Pagination(
      currentPage: json['currentPage'] as num?,
      limit: json['limit'] as num?,
      numberOfPages: json['NumberOfPages'] as num?,
    );
  }
}

class StageDatam {
  final String? id;
  final String? name;
  final String? slug;
  final String? comment;
  final List<String> reasons;
  final String? isStageTypeActivate;
  final String? createdAt;
  final String? updatedAt;
  final num? v;

  StageDatam({
    this.id,
    this.name,
    this.slug,
    this.comment,
    this.reasons = const [],
    this.isStageTypeActivate,
    this.createdAt,
    this.updatedAt,
    this.v,
  });

  factory StageDatam.fromJson(Map<String, dynamic> json) {
    return StageDatam(
      id: json['_id'] as String?,
      name: json['name'] as String?,
      slug: json['slug'] as String?,
      comment: json['Comment'] as String?,
      reasons:
          (json['reasons'] as List<dynamic>?)?.whereType<String>().toList() ??
          const [],
      isStageTypeActivate: json['isstagetypeactivate'] as String?,
      createdAt: json['createdAt'] as String?,
      updatedAt: json['updatedAt'] as String?,
      v: json['__v'] as num?,
    );
  }
}
