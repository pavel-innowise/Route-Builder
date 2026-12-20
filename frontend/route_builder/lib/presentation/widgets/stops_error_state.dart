import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entities/stops_failure.dart';
import '../components/primary_button.dart';

/// Message for each failure type (contracts/stops-api.md error table).
String failureMessage(StopsFailure failure) => switch (failure) {
  NetworkFailure() => AppStrings.errorNetwork,
  TimeoutFailure() => AppStrings.errorTimeout,
  RateLimitedFailure() => AppStrings.errorRateLimited,
  UnauthorizedFailure() => AppStrings.errorUnauthorized,
  ForbiddenFailure() => AppStrings.errorForbidden,
  NotFoundFailure() => AppStrings.errorNotFound,
  ValidationFailure() => AppStrings.errorValidation,
  ServerFailure() => AppStrings.errorServer,
  UnexpectedResponseFailure() => AppStrings.errorUnexpected,
};

/// Full-screen error with Retry. The design has no error screen, so it is
/// built from the empty state's tokens (docs/decisions.md).
class StopsErrorState extends StatelessWidget {
  const StopsErrorState({
    super.key,
    required this.failure,
    required this.onRetry,
    this.retryInSeconds,
  });

  final StopsFailure failure;
  final VoidCallback onRetry;

  /// Seconds left before Retry is allowed again (after a 429).
  final int? retryInSeconds;

  static const Key errorKey = Key('stops.error');
  static const Key retryKey = Key('stops.error.retry');

  @override
  Widget build(BuildContext context) {
    final waiting = retryInSeconds != null && retryInSeconds! > 0;
    return Padding(
      key: errorKey,
      padding: const EdgeInsets.fromLTRB(24, 46, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            failureMessage(failure),
            style: AppTypography.emptyTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.gap12),
          SizedBox(
            width: 160,
            child: KeyedSubtree(
              key: retryKey,
              child: PrimaryButton(
                label: waiting
                    ? AppStrings.retryIn(retryInSeconds!)
                    : AppStrings.retry,
                onPressed: waiting ? null : onRetry,
                height: AppSpacing.stepperButton,
                large: false,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
