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

  // Screen 2 · Instructions (contracts/instructions-screen-ui.md).
  static const String photosFromLastDelivery = 'Photos from the last delivery';
  static const String instructionsPlaceholder =
      'Special instructions for the driver…';
  static const String clearAll = 'Clear all';
  static const String dropOffPhoto = 'Photo of the drop-off point';
  static const String instructionsCaption =
      'Instructions save automatically and go to the driver when you finish';
  static const String instructionsMissing =
      'Add instructions for this stop before finishing';
  static const String removeFromRoute = 'Remove from route';
  static const String finishInstructions = 'Finish instructions';
  static const String photoEntrance = 'Entrance';
  static const String photoParking = 'Parking';
  static const String photoBackDoor = 'Back door';
  static const String photo = 'Photo';

  // Not designed (research R11, R12; docs/decisions.md).
  static const String noPhotos = 'No photos from the last delivery';
  static const String photosFailed = 'Couldn\'t load photos.';
  static const String dropOffComingSoon =
      'Adding a photo of the drop-off point is coming soon.';
  static const String routeSent = 'Route sent to the driver.';
  static const String createRouteFailed = 'Couldn\'t create the route.';
  static const String createRouteUnknown =
      'No answer from the server. The route may have been created without '
      'notifying the driver. Finish again to send it.';
  static const String notSentToDriver = 'Not sent to the driver';
  static const String routeLost =
      'The route could not be found. Finish again to resend it.';
  static String notNotified(List<String> names) =>
      'The driver wasn\'t notified about '
      '${names.length == 1 ? '1 stop' : '${names.length} stops'}: '
      '${names.join(', ')}.';

  static String counter(int count, int max) => '$count/$max';
  static String stopPosition(int index, int count) => 'Stop $index of $count';
  static String instructionsFieldLabel(int count, int max) =>
      'Special instructions for the driver, $count of $max characters';
}
