import 'stop.dart';

/// One page of stops (data-model.md › StopsPage).
final class StopsPage {
  const StopsPage({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.reportedTotal,
    required this.isLastPage,
    this.droppedInvalid = 0,
  });

  final List<Stop> items;
  final int page;
  final int pageSize;

  /// Backend `total`. Known to be one too high (D2); provisional only.
  final int? reportedTotal;

  /// True when the raw page held fewer than [pageSize] items (D3, D4).
  final bool isLastPage;

  /// Records left out because a required field was invalid.
  final int droppedInvalid;
}
