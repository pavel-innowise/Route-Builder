import '../../domain/entities/instructions_args.dart';

/// Navigation used by providers, so they can be tested without a widget tree.
abstract interface class AppNavigator {
  void goToInstructions(InstructionsArgs args);
}
