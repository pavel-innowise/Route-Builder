import '../../domain/entities/instructions_args.dart';

/// Navigation used by providers, so they can be tested without a widget tree.
abstract interface class AppNavigator {
  void goToInstructions(InstructionsArgs args);

  /// Returns to the Stops screen: pops Instructions when it is on top,
  /// otherwise goes to `/stops`.
  void backToStops();

  /// Shows a short, non-blocking message (research R12).
  void showMessage(String message);
}
