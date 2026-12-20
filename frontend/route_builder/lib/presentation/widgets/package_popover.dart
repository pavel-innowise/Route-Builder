import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entities/selected_stop.dart';
import '../components/primary_button.dart';
import '../providers/package_editor_controller.dart';
import '../providers/selection_provider.dart';
import 'stop_row.dart';

/// Opens the package quantity popover for [item], anchored under the row at
/// [rowRect] (design screen 3). Changes are kept in a draft until Save.
Future<void> showPackagePopover({
  required BuildContext context,
  required SelectedStop item,
  required Rect rowRect,
  required SelectionProvider selection,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.scrim,
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (dialogContext, _, _) =>
        PackagePopover(item: item, rowRect: rowRect, selection: selection),
    transitionBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

class PackagePopover extends StatefulWidget {
  const PackagePopover({
    super.key,
    required this.item,
    required this.rowRect,
    required this.selection,
  });

  final SelectedStop item;
  final Rect rowRect;
  final SelectionProvider selection;

  static const Key popoverKey = Key('stops.popover');
  static const Key minusKey = Key('stops.popover.minus');
  static const Key plusKey = Key('stops.popover.plus');
  static const Key valueKey = Key('stops.popover.value');
  static const Key saveKey = Key('stops.popover.save');

  /// Approximate popover height used to decide above/below placement.
  static const double estimatedHeight = 176;

  @override
  State<PackagePopover> createState() => _PackagePopoverState();
}

class _PackagePopoverState extends State<PackagePopover> {
  late final PackageEditorController _editor = PackageEditorController(
    initial: widget.item.packages,
    max: widget.item.stop.packagesMax,
  );
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    widget.selection.addListener(_onSelectionChanged);
  }

  @override
  void dispose() {
    widget.selection.removeListener(_onSelectionChanged);
    _editor.dispose();
    super.dispose();
  }

  /// Close when the stop is deselected while the popover is open; the draft
  /// is discarded (spec Edge Cases).
  void _onSelectionChanged() {
    if (!widget.selection.selection.contains(widget.item.stop.id)) _close();
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  void _save() {
    widget.selection.savePackages(widget.item.stop.id, _editor.draft);
    _close();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screenHeight = media.size.height;
    final rect = widget.rowRect;
    final fitsBelow =
        rect.bottom + AppSpacing.gap6 + PackagePopover.estimatedHeight <=
        screenHeight - media.padding.bottom;
    final saved =
        widget.selection.selection.packagesOf(widget.item.stop.id) ??
        widget.item.packages;

    return Stack(
      children: [
        Positioned(
          left: AppSpacing.screenHorizontal,
          right: AppSpacing.screenHorizontal,
          top: rect.top,
          child: IgnorePointer(
            child: Material(
              type: MaterialType.transparency,
              child: StopRow(
                stop: widget.item.stop,
                packages: saved,
                onTap: null,
                card: true,
              ),
            ),
          ),
        ),
        Positioned(
          left: AppSpacing.screenHorizontal,
          top: fitsBelow ? rect.bottom + AppSpacing.gap6 : null,
          bottom: fitsBelow ? null : screenHeight - rect.top + AppSpacing.gap6,
          width: AppSpacing.popoverWidth,
          child: Material(
            type: MaterialType.transparency,
            child: _PopoverCard(
              editor: _editor,
              onSave: _save,
              arrowOnTop: fitsBelow,
            ),
          ),
        ),
      ],
    );
  }
}

class _PopoverCard extends StatelessWidget {
  const _PopoverCard({
    required this.editor,
    required this.onSave,
    required this.arrowOnTop,
  });

  final PackageEditorController editor;
  final VoidCallback onSave;
  final bool arrowOnTop;

  @override
  Widget build(BuildContext context) {
    final arrow = Padding(
      padding: const EdgeInsets.only(left: 24),
      child: CustomPaint(
        size: const Size(16, 7),
        painter: _ArrowPainter(up: arrowOnTop),
      ),
    );
    final card = Container(
      key: PackagePopover.popoverKey,
      padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadii.r14),
        boxShadow: const [
          BoxShadow(
            color: AppColors.popoverShadow,
            blurRadius: 30,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: ListenableBuilder(
        listenable: editor,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.numberOfPackages,
              style: AppTypography.popoverLabel,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.gap12),
            Row(
              children: [
                _StepperButton(
                  key: PackagePopover.minusKey,
                  plus: false,
                  enabled: editor.canDecrement,
                  onTap: editor.decrement,
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    label: '${AppStrings.numberOfPackages}: ${editor.draft}',
                    excludeSemantics: true,
                    child: Text(
                      '${editor.draft}',
                      key: PackagePopover.valueKey,
                      textAlign: TextAlign.center,
                      style: AppTypography.stepperValue,
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                ),
                _StepperButton(
                  key: PackagePopover.plusKey,
                  plus: true,
                  enabled: editor.canIncrement,
                  onTap: editor.increment,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.gap12),
            KeyedSubtree(
              key: PackagePopover.saveKey,
              child: PrimaryButton(
                label: AppStrings.save,
                onPressed: onSave,
                height: AppSpacing.stepperButton,
                large: false,
              ),
            ),
          ],
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: arrowOnTop ? [arrow, card] : [card, arrow],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    super.key,
    required this.plus,
    required this.enabled,
    required this.onTap,
  });

  final bool plus;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Design: − is outlined, + is filled teal. Disabled buttons fade out.
    final filled = plus;
    final fg = filled ? AppColors.surface : AppColors.textPrimary;
    return Semantics(
      button: true,
      enabled: enabled,
      label: plus ? AppStrings.increase : AppStrings.decrease,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.35,
          child: Container(
            width: AppSpacing.stepperButton,
            height: AppSpacing.stepperButton,
            decoration: BoxDecoration(
              color: filled ? AppColors.primary : AppColors.surface,
              border: filled ? null : Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppRadii.r11),
            ),
            child: Icon(
              plus ? Icons.add_rounded : Icons.remove_rounded,
              size: 20,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({required this.up});
  final bool up;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (up) {
      path
        ..moveTo(0, size.height)
        ..lineTo(size.width / 2, 0)
        ..lineTo(size.width, size.height);
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width / 2, size.height)
        ..lineTo(size.width, 0);
    }
    canvas.drawPath(path, Paint()..color = AppColors.surface);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => oldDelegate.up != up;
}
