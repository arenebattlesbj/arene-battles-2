import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/arene_colors.dart';
import '../design/tokens.dart';

class BadgeEarnedOverlay extends StatefulWidget {
  const BadgeEarnedOverlay({
    super.key,
    required this.image,
    required this.name,
    this.onClose,
    this.duration = const Duration(milliseconds: 1400),
  });

  final String image;
  final String name;
  final VoidCallback? onClose;
  final Duration duration;

  @override
  State<BadgeEarnedOverlay> createState() => _BadgeEarnedOverlayState();
}

class _BadgeEarnedOverlayState extends State<BadgeEarnedOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  Timer? _closeTimer;
  var _closeRequested = false;

  @override
  void initState() {
    super.initState();
    unawaited(HapticFeedback.mediumImpact());
    _controller.forward();
    _closeTimer = Timer(const Duration(seconds: 2), _close);
  }

  @override
  void dispose() {
    _closeTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _close() {
    if (_closeRequested) return;
    _closeRequested = true;
    if (widget.onClose != null) {
      widget.onClose!();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _controller.value != 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.value = 1;
      });
    }
    return Scaffold(
      backgroundColor: AreneColors.abyss,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _close,
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: _BadgeCelebrationPainter()),
            ),
            SafeArea(
              child: Center(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final progress = reduceMotion ? 1.0 : _controller.value;
                    final badgeProgress = Curves.easeOutBack.transform(
                      (progress / .22).clamp(0, 1),
                    );
                    final badgeOpacity = Curves.easeOut.transform(
                      (progress / .18).clamp(0, 1),
                    );
                    final textVisible = progress >= .25;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Opacity(
                          opacity: badgeOpacity,
                          child: Transform.scale(
                            scale: badgeProgress,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 280,
                                  height: 280,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        AreneColors.gold.withValues(alpha: .38),
                                        AreneColors.gold.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                                Image.asset(
                                  widget.image,
                                  width: 220,
                                  height: 220,
                                  fit: BoxFit.contain,
                                  cacheWidth:
                                      (220 *
                                              MediaQuery.devicePixelRatioOf(
                                                context,
                                              ))
                                          .round(),
                                  cacheHeight:
                                      (220 *
                                              MediaQuery.devicePixelRatioOf(
                                                context,
                                              ))
                                          .round(),
                                  semanticLabel: widget.name,
                                ),
                                if (!reduceMotion)
                                  Positioned.fill(
                                    child: ClipOval(
                                      child: Align(
                                        alignment: Alignment(
                                          -1 + progress * 2,
                                          0,
                                        ),
                                        child: Container(
                                          width: 48,
                                          height: 250,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                AreneColors.gold.withValues(
                                                  alpha: 0,
                                                ),
                                                AreneColors.gold.withValues(
                                                  alpha: .68,
                                                ),
                                                AreneColors.gold.withValues(
                                                  alpha: 0,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (textVisible) ...[
                          const SizedBox(height: AreneTokens.space16),
                          Text(
                            '+1 badge',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: AreneColors.gold,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 40,
                                ),
                          ),
                          const SizedBox(height: AreneTokens.space8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AreneTokens.space24,
                              vertical: AreneTokens.space8,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: AreneColors.gold,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(
                                AreneTokens.radiusCard,
                              ),
                            ),
                            child: Text(
                              widget.name,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: AreneColors.gold,
                                    fontSize: 26,
                                  ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AreneTokens.space32),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeCelebrationPainter extends CustomPainter {
  const _BadgeCelebrationPainter();

  static const _confetti = [
    Offset(.08, .14),
    Offset(.86, .12),
    Offset(.16, .31),
    Offset(.78, .35),
    Offset(.92, .53),
    Offset(.12, .68),
    Offset(.84, .82),
    Offset(.24, .9),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .44);
    final outerRadius = size.longestSide * .62;
    for (var index = 0; index < 18; index++) {
      final angle = math.pi * 2 * index / 18;
      final halfWidth = index.isEven ? .035 : .02;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(angle - halfWidth) * outerRadius,
          center.dy + math.sin(angle - halfWidth) * outerRadius,
        )
        ..lineTo(
          center.dx + math.cos(angle + halfWidth) * outerRadius,
          center.dy + math.sin(angle + halfWidth) * outerRadius,
        )
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = AreneColors.gold.withValues(
            alpha: index.isEven ? .085 : .045,
          ),
      );
    }

    for (var index = 0; index < _confetti.length; index++) {
      final position = _confetti[index];
      canvas.save();
      canvas.translate(size.width * position.dx, size.height * position.dy);
      canvas.rotate(index * .62);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-4, -8, 8, 16),
          const Radius.circular(1),
        ),
        Paint()
          ..color = (index.isEven ? AreneColors.gold : AreneColors.action)
              .withValues(alpha: .78),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BadgeCelebrationPainter oldDelegate) => false;
}
