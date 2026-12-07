/// Model analitik limbah & slide *Haunting Wrapped* dari `GET /api/graveyard/analytics/`.
class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.code,
    required this.label,
    required this.count,
  });

  factory CategoryBreakdownItem.fromJson(Map<String, dynamic> json) =>
      CategoryBreakdownItem(
        code: (json['code'] as String?) ?? '',
        label: (json['label'] as String?) ?? '',
        count: _parseInt(json['count']),
      );

  final String code;
  final String label;
  final int count;
}

class ReasonRankItem {
  const ReasonRankItem({
    required this.code,
    required this.label,
    required this.count,
  });

  factory ReasonRankItem.fromJson(Map<String, dynamic> json) => ReasonRankItem(
        code: (json['code'] as String?) ?? '',
        label: (json['label'] as String?) ?? '',
        count: _parseInt(json['count']),
      );

  final String code;
  final String label;
  final int count;
}

class GraveyardAnalytics {
  const GraveyardAnalytics({
    required this.totalThisMonth,
    required this.lossThisMonth,
    required this.weightThisMonthKg,
    required this.topCategory,
    required this.topReason,
    required this.totalItems,
    required this.totalLoss,
    required this.totalWeightKg,
    required this.totalCarbonKg,
    required this.monthName,
    required this.categoryBreakdown,
  });

  factory GraveyardAnalytics.fromJson(Map<String, dynamic> json) {
    final topCatJson = json['top_category'];
    final topReasonJson = json['top_reason'];
    final breakdownRaw = json['category_breakdown'];
    return GraveyardAnalytics(
      totalThisMonth: _parseInt(json['total_this_month']),
      lossThisMonth: _parseDouble(json['loss_this_month']),
      weightThisMonthKg: _parseDouble(json['weight_this_month_kg']),
      topCategory: topCatJson is Map<String, dynamic>
          ? CategoryBreakdownItem.fromJson(topCatJson)
          : null,
      topReason: topReasonJson is Map<String, dynamic>
          ? ReasonRankItem.fromJson(topReasonJson)
          : null,
      totalItems: _parseInt(json['total_items']),
      totalLoss: _parseDouble(json['total_loss']),
      totalWeightKg: _parseDouble(json['total_weight_kg']),
      totalCarbonKg: _parseDouble(json['total_carbon_kg']),
      monthName: (json['month_name'] as String?) ?? '',
      categoryBreakdown: breakdownRaw is List
          ? breakdownRaw
              .whereType<Map<String, dynamic>>()
              .map(CategoryBreakdownItem.fromJson)
              .toList()
          : const [],
    );
  }

  final int totalThisMonth;
  final double lossThisMonth;
  final double weightThisMonthKg;
  final CategoryBreakdownItem? topCategory;
  final ReasonRankItem? topReason;
  final int totalItems;
  final double totalLoss;
  final double totalWeightKg;
  final double totalCarbonKg;
  final String monthName;
  final List<CategoryBreakdownItem> categoryBreakdown;
}

class WrappedSlide {
  const WrappedSlide({
    required this.tag,
    required this.headline,
    required this.detail,
    required this.tone,
    required this.statValue,
    required this.statLabel,
    required this.author,
    this.isQuote = false,
  });

  factory WrappedSlide.fromJson(Map<String, dynamic> json) => WrappedSlide(
        tag: (json['tag'] as String?) ?? '',
        headline: (json['headline'] as String?) ?? '',
        detail: (json['detail'] as String?) ?? '',
        tone: (json['tone'] as String?) ?? 'blood',
        statValue: (json['stat_value'] as String?) ?? '',
        statLabel: (json['stat_label'] as String?) ?? '',
        author: (json['author'] as String?) ?? '',
        isQuote: json['is_quote'] == true,
      );

  final String tag;
  final String headline;
  final String detail;
  final String tone;
  final String statValue;
  final String statLabel;
  final String author;
  final bool isQuote;
}

class GraveyardAnalyticsResponse {
  const GraveyardAnalyticsResponse({
    required this.analytics,
    required this.wrapped,
  });

  factory GraveyardAnalyticsResponse.fromJson(Map<String, dynamic> json) {
    final analyticsJson = json['analytics'];
    final wrappedRaw = json['wrapped'];
    return GraveyardAnalyticsResponse(
      analytics: GraveyardAnalytics.fromJson(
        analyticsJson is Map<String, dynamic> ? analyticsJson : const {},
      ),
      wrapped: wrappedRaw is List
          ? wrappedRaw
              .whereType<Map<String, dynamic>>()
              .map(WrappedSlide.fromJson)
              .toList()
          : const [],
    );
  }

  final GraveyardAnalytics analytics;
  final List<WrappedSlide> wrapped;
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _parseDouble(dynamic value, {double fallback = 0.0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}
