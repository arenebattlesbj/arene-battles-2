import 'package:flutter/material.dart';

import '../design/arene_colors.dart';
import '../design/tokens.dart';

enum GlowImageAnimation { respire, reflet }

class GlowImage extends StatefulWidget {
  const GlowImage({
    super.key,
    required this.image,
    required this.size,
    this.glowColor = AreneColors.gold,
    this.intensite = .65,
    this.verrouille = false,
    this.semanticLabel,
    this.animations = const {},
  });

  final String image;
  final double size;
  final Color glowColor;
  final double intensite;
  final bool verrouille;
  final String? semanticLabel;
  final Set<GlowImageAnimation> animations;

  @override
  State<GlowImage> createState() => _GlowImageState();
}

class _GlowImageState extends State<GlowImage> with TickerProviderStateMixin {
  late final AnimationController _breathController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final AnimationController _reflectionController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  var _breathe = false;
  var _reflect = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant GlowImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimations();
  }

  void _syncAnimations() {
    final enabled =
        !MediaQuery.disableAnimationsOf(context) && !widget.verrouille;
    final breathe =
        enabled && widget.animations.contains(GlowImageAnimation.respire);
    final reflect =
        enabled && widget.animations.contains(GlowImageAnimation.reflet);
    if (breathe == _breathe && reflect == _reflect) return;

    _breathe = breathe;
    _reflect = reflect;
    if (_breathe) {
      _breathController.repeat(reverse: true);
    } else {
      _breathController.stop();
      _breathController.value = 0;
    }
    if (_reflect) {
      _reflectionController.repeat();
    } else {
      _reflectionController.stop();
      _reflectionController.value = 0;
    }
  }

  @override
  void dispose() {
    _breathController.dispose();
    _reflectionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final pixelSize = (size * MediaQuery.devicePixelRatioOf(context)).round();
    final glowAlpha = (widget.intensite.clamp(0, 1) * .36).toDouble();

    Widget imageWidget = Image.asset(
      widget.image,
      width: size,
      height: size,
      fit: BoxFit.contain,
      cacheWidth: pixelSize,
      cacheHeight: pixelSize,
      semanticLabel: widget.semanticLabel,
    );

    if (widget.verrouille) {
      imageWidget = Opacity(
        opacity: .58,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[
            .2126,
            .7152,
            .0722,
            0,
            0,
            .2126,
            .7152,
            .0722,
            0,
            0,
            .2126,
            .7152,
            .0722,
            0,
            0,
            0,
            0,
            0,
            1,
            0,
          ]),
          child: imageWidget,
        ),
      );
    }

    final imageStack = SizedBox.square(
      dimension: size + AreneTokens.space16,
      child: AnimatedBuilder(
        animation: Listenable.merge([_breathController, _reflectionController]),
        builder: (context, child) {
          final breathScale = _breathe
              ? .8 + _breathController.value * .4
              : 1.0;
          final reflectionPosition = _reflect
              ? -1.5 + _reflectionController.value * 3
              : 0.0;
          return Stack(
            alignment: Alignment.center,
            children: [
              if (!widget.verrouille && glowAlpha > 0)
                Transform.scale(
                  scale: breathScale,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          widget.glowColor.withValues(
                            alpha: glowAlpha * (_breathe ? breathScale : 1),
                          ),
                          widget.glowColor.withValues(alpha: 0),
                        ],
                        stops: const [0, 1],
                      ),
                    ),
                    child: SizedBox.square(
                      dimension: size + AreneTokens.space16,
                    ),
                  ),
                ),
              ClipRect(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    imageWidget,
                    if (_reflect)
                      Transform.translate(
                        offset: Offset(reflectionPosition * size, 0),
                        child: Transform.rotate(
                          angle: -.35,
                          child: Container(
                            width: size * .2,
                            height: size * 1.5,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  widget.glowColor.withValues(alpha: .44),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
    return imageStack;
  }
}
