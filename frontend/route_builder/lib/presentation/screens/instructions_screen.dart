import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../domain/entities/selected_stop.dart';
import '../providers/instructions_provider.dart';
import '../providers/last_delivery_photos_provider.dart';
import '../widgets/drop_off_photo_entry.dart';
import '../widgets/feed_position_indicator.dart';
import '../widgets/finish_button_bar.dart';
import '../widgets/instruction_card.dart';
import '../widgets/instructions_banner.dart';
import '../widgets/instructions_field.dart';
import '../widgets/last_delivery_photos.dart';
import '../widgets/remove_from_route_background.dart';

/// Screen 2 · Instructions (design states 5–7). Expects an
/// [InstructionsProvider] above it.
class InstructionsScreen extends StatefulWidget {
  const InstructionsScreen({super.key});

  static const Key screenKey = Key('instructions.screen');
  static const Key feedKey = Key('instructions.feed');
  static Key cardKey(String id) => Key('instructions.card.$id');

  @override
  State<InstructionsScreen> createState() => _InstructionsScreenState();
}

class _InstructionsScreenState extends State<InstructionsScreen> {
  PageController? _controller;
  double _fraction = 0;
  bool _leaving = false;
  StreamSubscription<int>? _scrollRequests;

  /// Field block of the active card, used to keep it above the keyboard.
  final GlobalKey _activeFieldKey = GlobalKey(debugLabel: 'activeField');

  /// How far the feed is moved up while the keyboard is open (research R5).
  double _keyboardShift = 0;
  double _lastInset = 0;

  static const double _pageExtent = AppSpacing.cardHeight + AppSpacing.cardGap;

  PageController _controllerFor(double viewportHeight, int initialPage) {
    final fraction = (_pageExtent / viewportHeight).clamp(0.1, 1.0);
    final current = _controller;
    if (current != null && (fraction - _fraction).abs() < 0.001) {
      return current;
    }
    final page = current != null && current.hasClients
        ? (current.page ?? initialPage.toDouble()).round()
        : initialPage;
    _fraction = fraction;
    _controller = PageController(viewportFraction: fraction, initialPage: page);
    if (current != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => current.dispose());
    }
    return _controller!;
  }

  @override
  void initState() {
    super.initState();
    _scrollRequests = context
        .read<InstructionsProvider>()
        .scrollRequests
        .listen(_scrollTo);
  }

  /// Photos load for the active card and the next one (research R8).
  void _loadPhotos(List<SelectedStop> stops, int active) {
    final ids = [
      for (final i in [active, active + 1])
        if (i >= 0 && i < stops.length) stops[i].stop.id,
    ];
    final photos = context.read<LastDeliveryPhotosProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ids.forEach(photos.ensureLoaded);
    });
  }

  /// Brings the first card without instructions to the centre (FR-035).
  void _scrollTo(int index) {
    FocusScope.of(context).unfocus();
    final controller = _controller;
    if (controller == null || !controller.hasClients) return;
    final current = (controller.page ?? 0).round();
    if (current == index) return;
    unawaited(
      controller.animateToPage(
        index,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void dispose() {
    _scrollRequests?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  /// Moves the feed up just enough to keep the active field, its warning and
  /// its counter above the keyboard. The Finish bar stays where it is and is
  /// covered (FR-038, design state 6).
  void _fitAboveKeyboard(double inset) {
    if (inset == _lastInset) return;
    _lastInset = inset;
    if (inset <= 0) {
      if (_keyboardShift != 0) setState(() => _keyboardShift = 0);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box =
          _activeFieldKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
      final keyboardTop = MediaQuery.sizeOf(context).height - inset;
      final overflow = bottom + AppSpacing.gap8 - keyboardTop;
      if (overflow > 0) setState(() => _keyboardShift += overflow);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<InstructionsProvider>();
    final stops = context.select<InstructionsProvider, List<SelectedStop>>(
      (p) => p.stops,
    );
    final activeIndex = context.select<InstructionsProvider, int>(
      (p) => p.activeIndex,
    );
    if (stops.isEmpty) {
      if (!_leaving && !provider.isLeaving) {
        _leaving = true;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => provider.navigator.backToStops(),
        );
      }
      return const Scaffold(
        key: InstructionsScreen.screenKey,
        backgroundColor: AppColors.feedBackground,
      );
    }
    final topInset = MediaQuery.paddingOf(context).top;
    _loadPhotos(stops, activeIndex);
    _fitAboveKeyboard(MediaQuery.viewInsetsOf(context).bottom);
    final canPop = context.select<InstructionsProvider, bool>((p) => p.canPop);
    return PopScope(
      canPop: canPop,
      child: Scaffold(
        key: InstructionsScreen.screenKey,
        backgroundColor: AppColors.feedBackground,
        resizeToAvoidBottomInset: false,
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          // Tap outside closes the keyboard; not an action for screen readers.
          excludeFromSemantics: true,
          onTap: () => FocusScope.of(context).unfocus(),
          child: Stack(
            children: [
              const _Decor(),
              Column(
                children: [
                  SizedBox(height: topInset),
                  Expanded(
                    child: ClipRect(
                      child: Transform.translate(
                        offset: Offset(0, -_keyboardShift),
                        child: LayoutBuilder(
                          builder: (context, constraints) => _feed(
                            provider,
                            stops,
                            activeIndex,
                            constraints.maxHeight,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const _BottomBar(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _feed(
    InstructionsProvider provider,
    List<SelectedStop> stops,
    int activeIndex,
    double height,
  ) {
    final controller = _controllerFor(height, activeIndex);
    final cardHeight = (height - AppSpacing.cardGap).clamp(
      0.0,
      AppSpacing.cardHeight,
    );
    return Stack(
      children: [
        PageView.builder(
          key: InstructionsScreen.feedKey,
          controller: controller,
          scrollDirection: Axis.vertical,
          itemCount: stops.length,
          onPageChanged: (i) {
            FocusScope.of(context).unfocus();
            provider.setActive(i);
          },
          itemBuilder: (context, index) {
            final stop = stops[index];
            return _NeighbourTransform(
              controller: controller,
              index: index,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.cardSide,
                  ),
                  child: _Removable(
                    stopId: stop.stop.id,
                    child: InstructionCard(
                      stop: stop,
                      active: index == activeIndex,
                      height: cardHeight,
                      photos: LastDeliveryPhotos(stopId: stop.stop.id),
                      dropOff: DropOffPhotoEntry(
                        stopId: stop.stop.id,
                        onTap: () => provider.navigator.showMessage(
                          AppStrings.dropOffComingSoon,
                        ),
                      ),
                      field: KeyedSubtree(
                        key: index == activeIndex ? _activeFieldKey : null,
                        child: _CardField(stopId: stop.stop.id),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        Positioned(
          left: AppSpacing.indicatorLeft,
          top: 0,
          bottom: 0,
          child: Center(
            child: FeedPositionIndicator(
              count: stops.length,
              activeIndex: activeIndex,
            ),
          ),
        ),
      ],
    );
  }
}

/// Swipe right past half the card width to remove the stop (FR-025–FR-029,
/// research R6), plus the same action for screen readers. Disabled while
/// read-only.
class _Removable extends StatelessWidget {
  const _Removable({required this.stopId, required this.child});

  final String stopId;
  final Widget child;

  static const CustomSemanticsAction _remove = CustomSemanticsAction(
    label: AppStrings.removeFromRoute,
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.read<InstructionsProvider>();
    final readOnly = context.select<InstructionsProvider, bool>(
      (p) => p.readOnly,
    );
    return Semantics(
      customSemanticsActions: readOnly
          ? null
          : {_remove: () => provider.removeStop(stopId)},
      child: Dismissible(
        key: InstructionsScreen.cardKey(stopId),
        direction: readOnly
            ? DismissDirection.none
            : DismissDirection.startToEnd,
        dismissThresholds: const {DismissDirection.startToEnd: 0.5},
        background: const RemoveFromRouteBackground(),
        onUpdate: (details) {
          if (details.progress > 0) {
            FocusManager.instance.primaryFocus?.unfocus();
          }
        },
        onDismissed: (_) => provider.removeStop(stopId),
        child: child,
      ),
    );
  }
}

/// The instructions field of one card, rebuilt only when its own state
/// changes (typing rebuilds one card).
class _CardField extends StatelessWidget {
  const _CardField({required this.stopId});

  final String stopId;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<InstructionsProvider>();
    final (text, readOnly, notSent, missing) = context
        .select<InstructionsProvider, (String, bool, bool, bool)>(
          (p) => (
            p.textOf(stopId),
            p.readOnly,
            p.notSentIds.contains(stopId),
            p.missingIds.contains(stopId),
          ),
        );
    return InstructionsField(
      stopId: stopId,
      text: text,
      readOnly: readOnly,
      notSent: notSent,
      showWarning: missing,
      onChanged: (value) => provider.setText(stopId, value),
      onClear: () => provider.clearText(stopId),
    );
  }
}

/// Banner (when any) and the pinned Finish button.
class _BottomBar extends StatelessWidget {
  const _BottomBar();

  @override
  Widget build(BuildContext context) {
    final provider = context.read<InstructionsProvider>();
    final (message, busy, wait) = context
        .select<InstructionsProvider, (String?, bool, int?)>(
          (p) => (p.bannerMessage, p.busy, p.retryInSeconds),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message != null) InstructionsBannerView(message: message),
        FinishButtonBar(
          busy: busy,
          label: wait != null ? AppStrings.retryIn(wait) : null,
          onPressed: wait != null ? null : provider.finish,
        ),
      ],
    );
  }
}

/// Scales, fades and blurs a page by its distance from the current page
/// (research R4: neighbours at 0.8 × 0.94, 65 % opacity, 3 px blur).
class _NeighbourTransform extends StatelessWidget {
  const _NeighbourTransform({
    required this.controller,
    required this.index,
    required this.child,
  });

  final PageController controller;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        var page = controller.initialPage.toDouble();
        if (controller.hasClients && controller.position.haveDimensions) {
          page = controller.page ?? page;
        }
        final d = (index - page).abs().clamp(0.0, 1.0);
        final Widget transformed = Transform(
          alignment: Alignment.center,
          transform: Matrix4.diagonal3Values(
            1 - (1 - AppSpacing.neighbourScaleX) * d,
            1 - (1 - AppSpacing.neighbourScaleY) * d,
            1,
          ),
          child: Opacity(
            opacity: 1 - (1 - AppSpacing.neighbourOpacity) * d,
            child: child,
          ),
        );
        // Blur only off-centre pages. `enabled` keeps the widget tree the
        // same shape, so crossing the threshold does not rebuild the card.
        final sigma = AppSpacing.neighbourBlur * d;
        final result = ImageFiltered(
          enabled: d > 0.05,
          imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: transformed,
        );
        return IgnorePointer(ignoring: d > 0.5, child: result);
      },
    );
  }
}

/// The two decorative circles behind the feed.
class _Decor extends StatelessWidget {
  const _Decor();

  @override
  Widget build(BuildContext context) {
    return const Stack(
      children: [
        Positioned(top: -150, right: -90, child: _Circle(300)),
        Positioned(bottom: -110, left: -70, child: _Circle(220)),
      ],
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle(this.size);
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      color: AppColors.feedDecor,
      shape: BoxShape.circle,
    ),
  );
}
