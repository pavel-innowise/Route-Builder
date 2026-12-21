import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entities/selected_stop.dart';
import '../../domain/entities/selection_mode.dart';
import '../../domain/entities/stop.dart';
import '../../domain/services/stop_sorting.dart';
import '../providers/selection_provider.dart';
import '../providers/stops_provider.dart';
import '../widgets/alphabet_bar.dart';
import '../widgets/continue_button.dart';
import '../widgets/mode_switch.dart';
import '../widgets/package_popover.dart';
import '../widgets/route_header.dart';
import '../widgets/selected_stops_panel.dart';
import '../widgets/stop_row.dart';
import '../widgets/stops_empty_state.dart';
import '../widgets/stops_error_state.dart';
import '../widgets/stops_group_header.dart';
import '../widgets/stops_list_metrics.dart';
import '../widgets/stops_search_field.dart';
import '../widgets/stops_tabs.dart';

/// Screen 1 — Stops: pick stops for the route (spec 001-stops-selection).
///
/// Expects a [StopsProvider] and a [SelectionProvider] above it.
class StopsScreen extends StatefulWidget {
  const StopsScreen({super.key});

  static const Key listKey = Key('stops.list');
  static const Key loadMoreRetryKey = Key('stops.loadMore.retry');
  static const Key loadMoreProgressKey = Key('stops.loadMore.progress');
  static const Key loadingKey = Key('stops.loading');

  @override
  State<StopsScreen> createState() => _StopsScreenState();
}

class _Entry {
  const _Entry.header(this.letter) : stop = null;
  const _Entry.stop(Stop this.stop, this.letter);

  final Stop? stop;
  final String letter;
  bool get isHeader => stop == null;
}

class _StopsScreenState extends State<StopsScreen> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _search = TextEditingController();

  double _topBlockHeight = 0;
  bool _compactHeader = false;
  String? _currentLetter;
  Timer? _retryTicker;

  // List layout cache, rebuilt when the stops or the text scale change.
  List<Stop>? _entriesSource;
  bool _entriesWithHeaders = false;
  StopsListMetrics? _entriesMetrics;
  List<_Entry> _entries = const <_Entry>[];
  List<double> _extents = const <double>[];
  List<double> _offsets = const <double>[];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _retryTicker?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- layout

  void _rebuildEntries(
    List<Stop> stops,
    bool withHeaders,
    StopsListMetrics metrics,
  ) {
    if (identical(stops, _entriesSource) &&
        withHeaders == _entriesWithHeaders &&
        metrics.rowExtent == _entriesMetrics?.rowExtent) {
      return;
    }
    final entries = <_Entry>[];
    String? group;
    for (final stop in stops) {
      final key = groupKey(stop);
      if (withHeaders && key != group) entries.add(_Entry.header(key));
      group = key;
      entries.add(_Entry.stop(stop, key));
    }
    final extents = [
      for (final e in entries)
        e.isHeader ? metrics.headerExtent : metrics.rowExtent,
    ];
    final offsets = List<double>.filled(entries.length, 0);
    var y = 0.0;
    for (var i = 0; i < entries.length; i++) {
      offsets[i] = y;
      y += extents[i];
    }
    _entriesSource = stops;
    _entriesWithHeaders = withHeaders;
    _entriesMetrics = metrics;
    _entries = entries;
    _extents = extents;
    _offsets = offsets;
  }

  int _entryIndexAt(double y) {
    var lo = 0;
    var hi = _offsets.length - 1;
    var found = 0;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (_offsets[mid] <= y) {
        found = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return found;
  }

  // ---------------------------------------------------------------- scroll

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final offset = _scroll.offset;
    final compact = _compactHeader ? offset > 8 : offset > 24;
    if (compact != _compactHeader) setState(() => _compactHeader = compact);
    _updateCurrentLetter();
    // An alphabet jump moves the list but must not page (FR-039, T082).
    // Paging resumes with the next scroll the user makes.
    if (_jumpingToLetter) return;
    _pagingPausedByJump = false;
    _maybeLoadMore();
  }

  /// True only inside [_jumpToLetter]'s `jumpTo`.
  bool _jumpingToLetter = false;

  /// Set by an alphabet jump, cleared by the next user scroll.
  bool _pagingPausedByJump = false;

  /// A drag on the list resumes paging after a jump, even when the list is
  /// already at its end and the offset does not change.
  bool _onUserScrollStart(ScrollStartNotification n) {
    if (n.dragDetails != null && _pagingPausedByJump) {
      _pagingPausedByJump = false;
      _maybeLoadMore();
    }
    return false;
  }

  void _updateCurrentLetter() {
    if (_entries.isEmpty || !_scroll.hasClients) {
      if (_currentLetter != null) setState(() => _currentLetter = null);
      return;
    }
    final y = _scroll.offset - _topBlockHeight;
    final letter = _entries[y <= 0 ? 0 : _entryIndexAt(y)].letter;
    final value = letter == otherGroupKey ? null : letter;
    if (value != _currentLetter) setState(() => _currentLetter = value);
  }

  void _maybeLoadMore() {
    if (!_scroll.hasClients || !mounted) return;
    if (_scroll.position.extentAfter < AppConstants.loadMoreThreshold) {
      unawaited(context.read<StopsProvider>().loadMore());
    }
  }

  /// Jumps to the first displayed stop of [letter] (FR-039, SC-009).
  void _jumpToLetter(String letter) {
    if (!_scroll.hasClients) return;
    final index = _entries.indexWhere((e) => e.letter == letter);
    if (index < 0) return;
    final position = _scroll.position;
    final target = (_topBlockHeight + _offsets[index]).clamp(
      0.0,
      position.maxScrollExtent,
    );
    _jumpingToLetter = true;
    _pagingPausedByJump = true;
    try {
      _scroll.jumpTo(target);
    } finally {
      _jumpingToLetter = false;
    }
    setState(() => _currentLetter = letter);
  }

  // --------------------------------------------------------------- actions

  void _continue() =>
      context.read<SelectionProvider>().continueToInstructions();

  void _openPopover(Stop stop, Rect rowRect) {
    final selection = context.read<SelectionProvider>();
    final item = selection.selection.find(stop.id);
    if (item == null) return;
    unawaited(
      showPackagePopover(
        context: context,
        item: item,
        rowRect: rowRect,
        selection: selection,
      ),
    );
  }

  void _syncRetryTicker(StopsProvider list) {
    final waiting = list.retryInSeconds != null;
    if (waiting && _retryTicker == null) {
      _retryTicker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {});
        if (context.read<StopsProvider>().retryInSeconds == null) {
          _retryTicker?.cancel();
          _retryTicker = null;
        }
      });
    } else if (!waiting && _retryTicker != null) {
      _retryTicker?.cancel();
      _retryTicker = null;
    }
  }

  // ----------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final list = context.watch<StopsProvider>();
    final metrics = StopsListMetrics.of(context);
    _rebuildEntries(list.stops, !list.isSearching, metrics);
    _syncRetryTicker(list);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _updateCurrentLetter();
      if (!_pagingPausedByJump) _maybeLoadMore();
    });

    final showAlphabet =
        list.status == StopsStatus.ready || list.status == StopsStatus.empty;

    return Scaffold(
      backgroundColor: AppColors.screenBackground,
      body: Column(
        children: [
          _ClampedText(child: _Header(compact: _compactHeader)),
          _ClampedText(
            child: Selector<SelectionProvider, bool>(
              selector: (_, s) => s.selection.isEmpty,
              builder: (_, empty, _) =>
                  StopsTabs(onInstructions: empty ? null : _continue),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                NotificationListener<ScrollStartNotification>(
                  onNotification: _onUserScrollStart,
                  child: CustomScrollView(
                    key: StopsScreen.listKey,
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverToBoxAdapter(
                        child: _MeasureSize(
                          onChange: (size) {
                            _topBlockHeight = size.height;
                            _updateCurrentLetter();
                          },
                          child: _ClampedText(
                            child: _TopBlock(
                              controller: _search,
                              searching: list.isSearchActive,
                              onQueryChanged: list.onQueryChanged,
                              onClear: () {
                                _search.clear();
                                list.clearQuery();
                              },
                            ),
                          ),
                        ),
                      ),
                      ..._content(list),
                    ],
                  ),
                ),
                if (showAlphabet)
                  Positioned(
                    left: alphabetBarLeft,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: AlphabetBar(
                        activeLetters: list.activeLetters,
                        currentLetter: _currentLetter,
                        onLetter: _jumpToLetter,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _ClampedText(child: _BottomBar(onContinue: _continue)),
        ],
      ),
    );
  }

  List<Widget> _content(StopsProvider list) {
    switch (list.status) {
      case StopsStatus.loading:
        return const [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              key: StopsScreen.loadingKey,
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
        ];
      case StopsStatus.error:
        return [
          SliverToBoxAdapter(
            child: StopsErrorState(
              failure: list.failure!,
              retryInSeconds: list.retryInSeconds,
              onRetry: list.retry,
            ),
          ),
        ];
      case StopsStatus.empty:
        return const [SliverToBoxAdapter(child: StopsEmptyState())];
      case StopsStatus.ready:
        final query = list.activeQuery;
        return [
          SliverVariedExtentList.builder(
            itemCount: _entries.length,
            itemExtentBuilder: (index, _) =>
                index < _extents.length ? _extents[index] : null,
            itemBuilder: (context, index) {
              final entry = _entries[index];
              if (entry.isHeader) return StopsGroupHeader(letter: entry.letter);
              return _StopRowItem(
                stop: entry.stop!,
                query: query,
                onEditPackages: _openPopover,
              );
            },
          ),
          SliverToBoxAdapter(child: _ListFooter(list: list)),
        ];
    }
  }
}

/// Header figures: Default totals, or the selected packages (FR-002–FR-005).
class _Header extends StatelessWidget {
  const _Header({required this.compact});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final totals = context.select<StopsProvider, BrowseTotals?>(
      (p) => p.browseTotals,
    );
    final selected = context.select<SelectionProvider, (bool, int)>(
      (s) => (s.selection.isEmpty, s.selection.totalPackages),
    );
    final String? stats;
    if (!selected.$1) {
      stats = AppStrings.packages(selected.$2);
    } else if (totals != null) {
      stats = AppStrings.headerDefault(totals.packages, totals.stops);
    } else {
      stats = null; // never "0 packages | 0 stops" while loading
    }
    return RouteHeader(stats: stats, compact: compact);
  }
}

class _TopBlock extends StatelessWidget {
  const _TopBlock({
    required this.controller,
    required this.searching,
    required this.onQueryChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final bool searching;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final state = context.select<SelectionProvider, (bool, SelectionMode)>(
      (s) => (s.selection.isEmpty, s.selection.mode),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: AppSpacing.gap12,
      ),
      child: Column(
        children: [
          if (state.$1) ...[
            ModeSwitch(
              mode: state.$2,
              onChanged: context.read<SelectionProvider>().setMode,
            ),
            const SizedBox(height: AppSpacing.gap10),
          ],
          StopsSearchField(
            controller: controller,
            searching: searching,
            onChanged: onQueryChanged,
            onClear: onClear,
          ),
        ],
      ),
    );
  }
}

/// Rebuilds only when this stop's selection changes.
class _StopRowItem extends StatelessWidget {
  const _StopRowItem({
    required this.stop,
    required this.query,
    required this.onEditPackages,
  });

  final Stop stop;
  final String query;
  final void Function(Stop stop, Rect rowRect) onEditPackages;

  @override
  Widget build(BuildContext context) {
    final packages = context.select<SelectionProvider, int?>(
      (s) => s.selection.packagesOf(stop.id),
    );
    return StopRow(
      stop: stop,
      packages: packages,
      query: query,
      onTap: () => context.read<SelectionProvider>().toggle(stop),
      onEditPackages: (rect) => onEditPackages(stop, rect),
    );
  }
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.list});
  final StopsProvider list;

  @override
  Widget build(BuildContext context) {
    Widget? child;
    if (list.isLoadingMore) {
      child = const SizedBox(
        key: StopsScreen.loadMoreProgressKey,
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary,
        ),
      );
    } else if (list.loadMoreFailure != null) {
      final wait = list.retryInSeconds;
      child = Column(
        children: [
          Text(
            AppStrings.loadMoreFailed,
            style: AppTypography.emptyBody,
            textAlign: TextAlign.center,
          ),
          Semantics(
            button: true,
            enabled: wait == null,
            child: GestureDetector(
              key: StopsScreen.loadMoreRetryKey,
              behavior: HitTestBehavior.opaque,
              onTap: wait == null ? list.retry : null,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.gap12),
                child: Text(
                  wait == null ? AppStrings.retry : AppStrings.retryIn(wait),
                  style: AppTypography.tabActive,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.gap12),
      child: Center(child: child ?? const SizedBox.shrink()),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.onContinue});
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final items = context.select<SelectionProvider, List<SelectedStop>>(
      (s) => s.selection.items,
    );
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.only(
        top: items.isEmpty ? AppSpacing.bottomBarTop : AppSpacing.gap10,
        bottom: bottomInset > AppSpacing.bottomBarBottom
            ? bottomInset
            : AppSpacing.bottomBarBottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (items.isNotEmpty)
            SelectedStopsPanel(
              items: items,
              onRemove: context.read<SelectionProvider>().remove,
            ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal,
            ),
            child: ContinueButton(count: items.length, onPressed: onContinue),
          ),
        ],
      ),
    );
  }
}

/// Reports its child's size after layout.
class _MeasureSize extends SingleChildRenderObjectWidget {
  const _MeasureSize({required this.onChange, required super.child});

  final ValueChanged<Size> onChange;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureSize(onChange);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMeasureSize renderObject,
  ) {
    renderObject.onChange = onChange;
  }
}

class _RenderMeasureSize extends RenderProxyBox {
  _RenderMeasureSize(this.onChange);

  ValueChanged<Size> onChange;
  Size? _last;

  @override
  void performLayout() {
    super.performLayout();
    final current = size;
    if (current == _last) return;
    _last = current;
    WidgetsBinding.instance.addPostFrameCallback((_) => onChange(current));
  }
}

/// Caps text scaling for fixed chrome (AppConstants.chromeMaxTextScale).
class _ClampedText extends StatelessWidget {
  const _ClampedText({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: AppConstants.chromeMaxTextScale,
    child: child,
  );
}
