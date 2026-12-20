import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../components/primary_button.dart';

/// "Continue (N stops)" — disabled with no selection (FR-036).
class ContinueButton extends StatelessWidget {
  const ContinueButton({
    super.key,
    required this.count,
    required this.onPressed,
  });

  final int count;
  final VoidCallback onPressed;

  static const Key buttonKey = Key('stops.continue');

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: buttonKey,
      child: PrimaryButton(
        label: AppStrings.continueLabel(count),
        onPressed: count > 0 ? onPressed : null,
      ),
    );
  }
}
