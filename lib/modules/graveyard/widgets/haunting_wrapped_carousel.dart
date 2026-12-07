import 'dart:async';

import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';
import '../models/graveyard_analytics.dart';

/// Carousel interaktif *"The Haunting Wrapped: Bisikan Arwah Pangan"*.
///
/// Mendukung indikator progress ala Stories, putar otomatis, swipe horizontal,
/// tahan (long-press) untuk menjeda, serta tombol Jeda/Lanjut dan Sebelumnya/Berikutnya.
class HauntingWrappedCarousel extends StatefulWidget {
  const HauntingWrappedCarousel({
    super.key,
    required this.slides,
    this.slideDuration = const Duration(seconds: 8),
  });

  final List<WrappedSlide> slides;
  final Duration slideDuration;

  @override
  State<HauntingWrappedCarousel> createState() =>
      _HauntingWrappedCarouselState();
}

class _HauntingWrappedCarouselState extends State<HauntingWrappedCarousel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progressController;
  late final PageController _pageController;

  int _currentIndex = 0;
  bool _manuallyPaused = false;
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _progressController = AnimationController(
      vsync: this,
      duration: widget.slideDuration,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            mounted &&
            widget.slides.length > 1) {
          _goToSlide((_currentIndex + 1) % widget.slides.length);
        }
      });
    _syncPlayback();
  }

  @override
  void didUpdateWidget(covariant HauntingWrappedCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.slideDuration != oldWidget.slideDuration) {
      _progressController.duration = widget.slideDuration;
    }
    if (widget.slides.isEmpty) {
      _progressController.stop();
      return;
    }
    if (_currentIndex >= widget.slides.length) {
      _currentIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
      _progressController.value = 0;
    }
    _syncPlayback();
  }

  @override
  void dispose() {
    _progressController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  bool get _canAutoAdvance =>
      widget.slides.length > 1 && !_manuallyPaused && !_holding;

  void _syncPlayback({bool reset = false}) {
    if (widget.slides.length <= 1) {
      _progressController.stop();
      _progressController.value = 1.0;
      return;
    }
    if (reset) {
      _progressController.value = 0.0;
    }
    if (_canAutoAdvance) {
      unawaited(_progressController.forward());
    } else {
      _progressController.stop();
    }
  }

  void _goToSlide(int targetIndex) {
    if (widget.slides.isEmpty) return;
    final wrapped =
        ((targetIndex % widget.slides.length) + widget.slides.length) %
            widget.slides.length;
    setState(() => _currentIndex = wrapped);
    if (_pageController.hasClients) {
      unawaited(
        _pageController.animateToPage(
          wrapped,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        ),
      );
    }
    _syncPlayback(reset: true);
  }

  void _toggleManualPause() {
    setState(() => _manuallyPaused = !_manuallyPaused);
    _syncPlayback();
  }

  Color _toneColor(PnPalette palette, String tone) => switch (tone) {
        'frost' => palette.frost,
        'ember' => palette.ember,
        'hex' => palette.hex,
        'ecto' => palette.ecto,
        _ => palette.blood,
      };

  @override
  Widget build(BuildContext context) {
    if (widget.slides.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final slides = widget.slides;
    final activeTone = _toneColor(palette, slides[_currentIndex].tone);

    final statusHint = _holding
        ? 'Ditahan · Lepas untuk lanjut'
        : _manuallyPaused
            ? 'Rotasi dijeda · Tekan Lanjut'
            : 'Geser atau tahan untuk jeda';

    return GestureDetector(
      key: const Key('haunting-wrapped-container'),
      onLongPressStart: (_) {
        setState(() => _holding = true);
        _syncPlayback();
      },
      onLongPressEnd: (_) {
        setState(() => _holding = false);
        _syncPlayback();
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: activeTone.withValues(alpha: 0.6),
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedBuilder(
              key: const Key('wrapped-progress-bars'),
              animation: _progressController,
              builder: (context, _) {
                return Row(
                  children: [
                    for (var i = 0; i < slides.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: i < _currentIndex
                                ? 1.0
                                : i == _currentIndex
                                    ? _progressController.value
                                    : 0.0,
                            minHeight: 3.5,
                            color: activeTone,
                            backgroundColor: palette.raised,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 196,
              child: PageView.builder(
                key: const Key('wrapped-pageview'),
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: (index) {
                  if (_currentIndex != index) {
                    setState(() => _currentIndex = index);
                    _syncPlayback(reset: true);
                  }
                },
                itemBuilder: (context, index) => _WrappedSlideBody(
                  slide: slides[index],
                  index: index,
                  total: slides.length,
                  accent: _toneColor(palette, slides[index].tone),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Divider(
              height: 1,
              color: theme.colorScheme.outline.withValues(alpha: 0.25),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton.icon(
                  key: const Key('wrapped-toggle-pause'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    side: BorderSide(
                      color: _manuallyPaused
                          ? palette.ember
                          : theme.colorScheme.outline.withValues(alpha: 0.55),
                    ),
                    foregroundColor: _manuallyPaused
                        ? palette.ember
                        : theme.colorScheme.onSurface,
                  ),
                  onPressed: slides.length > 1 ? _toggleManualPause : null,
                  icon: Icon(
                    _manuallyPaused ? Icons.play_arrow : Icons.pause,
                    size: 16,
                  ),
                  label: Text(_manuallyPaused ? 'Lanjut' : 'Jeda'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statusHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.muted,
                      fontSize: 11,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('wrapped-prev-btn'),
                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  padding: EdgeInsets.zero,
                  onPressed: slides.length > 1
                      ? () => _goToSlide(_currentIndex - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                  tooltip: 'Slide sebelumnya',
                ),
                IconButton(
                  key: const Key('wrapped-next-btn'),
                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  padding: EdgeInsets.zero,
                  onPressed: slides.length > 1
                      ? () => _goToSlide(_currentIndex + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                  tooltip: 'Slide berikutnya',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WrappedSlideBody extends StatelessWidget {
  const _WrappedSlideBody({
    required this.slide,
    required this.index,
    required this.total,
    required this.accent,
  });

  final WrappedSlide slide;
  final int index;
  final int total;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = PnPalette.of(context);
    final mono = AppTheme.mono(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: accent.withValues(alpha: 0.6)),
                ),
                child: Text(
                  slide.tag,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '0${index + 1} / 0$total',
              style: mono.copyWith(color: palette.muted, fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slide.headline,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontStyle:
                        slide.isQuote ? FontStyle.italic : FontStyle.normal,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  slide.detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
                if (slide.author.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '— ${slide.author}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: accent,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (slide.statValue.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: palette.raised.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    slide.statLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.muted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  slide.statValue,
                  style: mono.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
