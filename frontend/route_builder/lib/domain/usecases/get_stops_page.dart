import '../../core/constants/app_constants.dart';
import '../../core/utils/result.dart';
import '../entities/stops_failure.dart';
import '../entities/stops_page.dart';
import '../repositories/stops_repository.dart';

/// Loads one page of stops with the app's paging defaults.
final class GetStopsPage {
  const GetStopsPage(this._repository);

  final StopsRepository _repository;

  Future<Result<StopsPage, StopsFailure>> call({
    required int page,
    String query = '',
    CancelSignal? cancel,
  }) {
    return _repository.fetchStops(
      page: page,
      pageSize: AppConstants.pageSize,
      query: query.isEmpty ? null : query,
      cancel: cancel,
    );
  }
}
