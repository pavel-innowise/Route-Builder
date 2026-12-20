/// UI strings from the design and contracts/stops-screen-ui.md.
abstract final class AppStrings {
  static const String appTitle = 'Route Builder';
  static const String tabStops = 'Stops';
  static const String tabInstructions = 'Instructions';
  static const String modeOneStop = 'One stop';
  static const String modeOneStopSubtitle = 'Single delivery';
  static const String modeMultiStop = 'Multi-stop route';
  static const String modeMultiStopSubtitle = 'Several stops';
  static const String badgeNew = 'New';
  static const String searchPlaceholder = 'Search by name, street, or phone';
  static const String emptyTitle = 'No stop found';
  static const String emptyBody =
      'Try another street or enter an address manually';
  static const String numberOfPackages = 'Number of packages';
  static const String save = 'Save';
  static const String retry = 'Retry';
  static const String removeStop = 'Remove';
  static const String decrease = 'Decrease number of packages';
  static const String increase = 'Increase number of packages';
  static const String clearSearch = 'Clear search';

  static String packages(int n) => n == 1 ? '1 package' : '$n packages';
  static String stops(int n) => n == 1 ? '1 stop' : '$n stops';
  static String headerDefault(int packagesTotal, int stopsTotal) =>
      '${packages(packagesTotal)} | ${stops(stopsTotal)}';
  static String selectedStopsSemantics(int n) => 'Selected stops, $n';
  static String continueLabel(int n) => 'Continue (${stops(n)})';
  static String quantity(int n) => '$n×';

  // Error state messages per failure type.
  static const String errorNetwork =
      'No connection. Check your network and try again.';
  static const String errorTimeout = 'The server took too long to respond.';
  static const String errorRateLimited =
      'Too many requests. Please wait a moment.';
  static const String errorUnauthorized = 'Your session is not authorized.';
  static const String errorForbidden = 'You don\'t have access to these stops.';
  static const String errorNotFound = 'The stops list could not be found.';
  static const String errorValidation = 'The request was not accepted.';
  static const String errorServer = 'Something went wrong on the server.';
  static const String errorUnexpected =
      'The server sent an unexpected response.';
  static String retryIn(int seconds) => 'Retry in ${seconds}s';
  static const String loadMoreFailed = 'Couldn\'t load more stops.';
}
