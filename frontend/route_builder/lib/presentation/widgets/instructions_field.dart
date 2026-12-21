import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/services/instructions_policy.dart';
import '../components/warning_note.dart';

/// Cuts input with [InstructionsPolicy.fit] (FR-016, research R2): typing past
/// the limit is ignored and pasted text is cut on a grapheme boundary.
class InstructionsLengthFormatter extends TextInputFormatter {
  const InstructionsLengthFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (InstructionsPolicy.length(newValue.text) <=
        InstructionsPolicy.maxLength) {
      return newValue;
    }
    // Typing or pasting into a full field keeps the old value: nothing fits.
    if (InstructionsPolicy.length(oldValue.text) >=
            InstructionsPolicy.maxLength &&
        _isInsertion(oldValue.text, newValue.text)) {
      return oldValue;
    }
    final fitted = InstructionsPolicy.fit(newValue.text);
    final offset = newValue.selection.baseOffset.clamp(0, fitted.length);
    return TextEditingValue(
      text: fitted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  /// True when [next] is [old] with text added and nothing removed.
  static bool _isInsertion(String old, String next) {
    if (next.length <= old.length) return false;
    var prefix = 0;
    while (prefix < old.length &&
        old.codeUnitAt(prefix) == next.codeUnitAt(prefix)) {
      prefix++;
    }
    var suffix = 0;
    while (suffix < old.length - prefix &&
        old.codeUnitAt(old.length - 1 - suffix) ==
            next.codeUnitAt(next.length - 1 - suffix)) {
      suffix++;
    }
    return prefix + suffix == old.length;
  }
}

/// The instructions field with its counter, Clear all, warning and
/// "not sent" note (FR-015–FR-020, FR-034, FR-040c).
class InstructionsField extends StatefulWidget {
  const InstructionsField({
    super.key,
    required this.stopId,
    required this.text,
    required this.onChanged,
    this.readOnly = false,
    this.showWarning = false,
    this.notSent = false,
    this.onClear,
    this.focusNode,
  });

  final String stopId;
  final String text;
  final ValueChanged<String> onChanged;
  final bool readOnly;
  final bool showWarning;
  final bool notSent;

  /// Clear all. `null` hides the link (it is added by User Story 3).
  final VoidCallback? onClear;
  final FocusNode? focusNode;

  static Key fieldKey(String id) => Key('instructions.card.$id.field');
  static Key counterKey(String id) => Key('instructions.card.$id.counter');
  static Key clearKey(String id) => Key('instructions.card.$id.clear');
  static Key warningKey(String id) => Key('instructions.card.$id.warning');
  static Key notSentKey(String id) => Key('instructions.card.$id.notSent');

  @override
  State<InstructionsField> createState() => _InstructionsFieldState();
}

class _InstructionsFieldState extends State<InstructionsField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.text,
  );
  FocusNode? _ownFocus;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  @override
  void didUpdateWidget(InstructionsField old) {
    super.didUpdateWidget(old);
    if (widget.showWarning && !old.showWarning) {
      // Screen readers hear the warning when it appears (FR-034).
      SemanticsService.sendAnnouncement(
        View.of(context),
        AppStrings.instructionsMissing,
        Directionality.of(context),
      );
    }
    if (widget.text != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.text,
        selection: TextSelection.collapsed(offset: widget.text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = InstructionsPolicy.length(widget.text);
    const max = InstructionsPolicy.maxLength;
    final hasText = widget.text.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          // The TextField inside carries the label and actions.
          excludeFromSemantics: true,
          onTap: widget.readOnly ? null : _focus.requestFocus,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.fieldMinHeight,
            ),
            padding: const EdgeInsets.all(AppSpacing.fieldPadding),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.r10),
              border: widget.showWarning
                  ? Border.all(color: AppColors.warning, width: 1.5)
                  : Border.all(color: AppColors.border),
            ),
            child: Semantics(
              label: AppStrings.instructionsFieldLabel(count, max),
              child: TextField(
                key: InstructionsField.fieldKey(widget.stopId),
                controller: _controller,
                focusNode: _focus,
                readOnly: widget.readOnly,
                minLines: 1,
                maxLines: 5,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                style: AppTypography.instructionsText,
                cursorColor: AppColors.primary,
                inputFormatters: const [InstructionsLengthFormatter()],
                onChanged: widget.onChanged,
                onTapOutside: (_) => _focus.unfocus(),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: AppStrings.instructionsPlaceholder,
                  hintStyle: AppTypography.instructionsPlaceholder,
                ),
              ),
            ),
          ),
        ),
        if (widget.showWarning) ...[
          const SizedBox(height: AppSpacing.cardGapInner),
          KeyedSubtree(
            key: InstructionsField.warningKey(widget.stopId),
            child: const WarningNote(message: AppStrings.instructionsMissing),
          ),
        ],
        if (widget.notSent) ...[
          const SizedBox(height: AppSpacing.cardGapInner),
          KeyedSubtree(
            key: InstructionsField.notSentKey(widget.stopId),
            child: const WarningNote(message: AppStrings.notSentToDriver),
          ),
        ],
        const SizedBox(height: AppSpacing.cardGapInner),
        // Both sides shrink rather than overflow at large text sizes.
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  AppStrings.counter(count, max),
                  key: InstructionsField.counterKey(widget.stopId),
                  textDirection: TextDirection.ltr,
                  style: AppTypography.counter,
                ),
              ),
            ),
            if (widget.onClear != null) ...[
              const SizedBox(width: AppSpacing.gap8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: _ClearAll(
                    key: InstructionsField.clearKey(widget.stopId),
                    enabled: hasText && !widget.readOnly,
                    onTap: widget.onClear!,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ClearAll extends StatelessWidget {
  const _ClearAll({super.key, required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.gap4),
          child: Text(
            AppStrings.clearAll,
            style: enabled
                ? AppTypography.clearAll
                : AppTypography.clearAllInactive,
          ),
        ),
      ),
    );
  }
}
