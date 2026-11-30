import 'dart:async';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/design/arene_colors.dart';
import 'arena_backdrop.dart';
import 'person_segmenter.dart';

/// Test « Studio Arène » : le créateur filme depuis chez lui ; l'application le détoure, le place
/// sur la scène de l'arène, l'éclaire aux couleurs de son camp et le guide (coach studio).
/// Mesures affichées et écrites dans le journal (adb logcat | grep STUDIO_PERF).
class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  CameraController? _camera;
  CameraDescription? _description;
  final _segmenter = PersonSegmenter();
  PersonFrame? _frame;
  String? _error;

  bool _arena = true;

  /// Calques de l'effet Arène, désactivables un par un pour comparer (outil de test).
  final _layers = {
    'Fond': true,
    'Découpe': true,
    'Halo': true,
    'Liseré': true,
    'Projecteur': true,
    'Étalonnage': true,
  };
  bool _on(String layer) => _arena && _layers[layer]!;
  bool _campA = true;

  final _clock = Stopwatch()..start();
  Duration? _firstMask;
  int _camFrames = 0, _segFrames = 0, _uiFrames = 0;
  String _perf = 'Mesure en cours…';
  Timer? _perfTimer;
  DateTime _lastExposure = DateTime(0);
  bool _exposureOnPerson = false;

  Color get _campColor => _campA ? AreneColors.campA : AreneColors.campB;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _perfTimer = Timer.periodic(const Duration(seconds: 2), (_) => _report());
    _start();
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _perfTimer?.cancel();
    final camera = _camera;
    _camera = null;
    camera?.dispose();
    _segmenter.close();
    _frame?.dispose();
    super.dispose();
  }

  void _onTimings(List<FrameTiming> timings) => _uiFrames += timings.length;

  Future<void> _start() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', 'aucune caméra');
      final description = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        description,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await controller.initialize();
      _description = description;
      _camera = controller;
      await controller.startImageStream(_onImage);
      if (mounted) setState(() {});
    } on CameraException catch (e) {
      if (mounted) {
        setState(
          () => _error = 'Caméra indisponible : ${e.description ?? e.code}',
        );
      }
    }
  }

  Future<void> _onImage(CameraImage image) async {
    _camFrames++;
    final camera = _camera, description = _description;
    if (camera == null || description == null) return;
    final PersonFrame? frame;
    try {
      frame = await _segmenter.process(
        image,
        description,
        camera.value.deviceOrientation,
      );
    } on PlatformException catch (e) {
      // Une erreur de détourage s'affiche à l'écran au lieu de passer inaperçue.
      if (mounted && _error == null) {
        setState(() => _error = 'Détourage impossible : ${e.code}');
      }
      return;
    }
    if (frame == null) return;
    if (!mounted) {
      frame.dispose();
      return;
    }
    _segFrames++;
    _firstMask ??= _clock.elapsed;
    final previous = _frame;
    setState(() => _frame = frame);
    previous?.dispose();
    _exposeOnPerson(frame);
  }

  /// Exposition réglée sur la personne (son visage), pas sur la pièce : juste pour les peaux foncées.
  Future<void> _exposeOnPerson(PersonFrame frame) async {
    final camera = _camera;
    if (camera == null || frame.coverage < .05) return;
    if (DateTime.now().difference(_lastExposure) < const Duration(seconds: 2)) {
      return;
    }
    _lastExposure = DateTime.now();
    final point = Offset(
      frame.centerX.clamp(.05, .95),
      (frame.top + .08).clamp(.05, .95),
    );
    try {
      await camera.setExposurePoint(point);
      await camera.setFocusPoint(point);
      _exposureOnPerson = true;
    } on CameraException {
      _exposureOnPerson =
          false; // point d'exposition non pris en charge par cette caméra
    }
  }

  void _report() {
    final cam = _camFrames / 2, seg = _segFrames / 2, ui = _uiFrames / 2;
    _camFrames = _segFrames = _uiFrames = 0;
    final first = _firstMask == null
        ? '…'
        : '${(_firstMask!.inMilliseconds / 1000).toStringAsFixed(1)} s';
    final frame = _frame;
    debugPrint(
      'STUDIO_PERF cam=$cam seg=$seg ui=$ui first_mask=$first '
      'coverage=${frame?.coverage.toStringAsFixed(2)} brightness=${frame?.brightness.toStringAsFixed(0)}',
    );
    if (mounted) {
      setState(
        () => _perf =
            'Caméra ${cam.toStringAsFixed(0)} i/s · détourage ${seg.toStringAsFixed(0)} i/s · '
            'écran ${ui.toStringAsFixed(0)} i/s\nPremier détourage en $first',
      );
    }
  }

  /// Le coach studio : une consigne à la fois, la plus importante d'abord.
  (String, bool) _coach(PersonFrame? f) {
    if (f == null) return ('Le coach regarde ton image…', false);
    if (f.coverage < .03) return ('Mets-toi face à la caméra.', false);
    if (f.brightness < 70) {
      return ('Trop sombre : tourne-toi vers une fenêtre ou une lampe.', false);
    }
    if (f.coverage > .55) return ('Recule d\'un pas.', false);
    if (f.coverage < .12) return ('Approche-toi un peu.', false);
    if ((f.centerX - .5).abs() > .18) {
      return ('Décale-toi vers le centre.', false);
    }
    if (f.top < .03) {
      return ('Baisse un peu le téléphone : ta tête touche le bord.', false);
    }
    return ('Parfait, tu brilles. Tu peux passer en direct.', true);
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    final (advice, ready) = _coach(_frame);
    return Scaffold(
      backgroundColor: AreneColors.night,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_on('Fond')) ArenaBackdrop(camp: _campColor),
          if (camera != null && camera.value.isInitialized) _scene(camera),
          if (_on('Projecteur')) const _Spotlight(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back),
                        tooltip: 'Retour',
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'STUDIO ARÈNE',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _Panel(
                    child: Text(
                      _perf,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFeatures: [ui.FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final layer in _layers.keys)
                        FilterChip(
                          label: Text(
                            layer,
                            style: const TextStyle(fontSize: 12),
                          ),
                          selected: _layers[layer]!,
                          onSelected: (v) => setState(() => _layers[layer] = v),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    _Panel(
                      child: Text(
                        _error!,
                        style: const TextStyle(color: AreneColors.error),
                      ),
                    ),
                  ],
                  const Spacer(),
                  _Panel(
                    child: Row(
                      children: [
                        Icon(
                          ready
                              ? Icons.check_circle
                              : Icons.tips_and_updates_outlined,
                          color: ready
                              ? AreneColors.success
                              : AreneColors.ivory,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            advice,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_exposureOnPerson) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'Exposition réglée sur toi, pas sur la pièce.',
                      style: TextStyle(fontSize: 12, color: AreneColors.muted),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _Toggle(
                          left: 'Brut',
                          right: 'Arène',
                          rightOn: _arena,
                          onChanged: (v) => setState(() => _arena = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Toggle(
                          left: 'Camp A',
                          right: 'Camp B',
                          rightOn: !_campA,
                          dots: true,
                          onChanged: (v) => setState(() => _campA = !v),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// La caméra en plein écran. En mode Arène : la personne détourée, éclairée par la scène.
  Widget _scene(CameraController camera) {
    final preview = camera.value.previewSize!;
    final portrait = Size(preview.height, preview.width);
    final mask = _frame?.mask, rim = _frame?.rim;
    final mirror = _description?.lensDirection == CameraLensDirection.front;
    // Sans personne détectée, pas d'effet de détourage : la scène reste vide et le coach guide.
    final lit = _arena && mask != null && _frame!.coverage > .02;
    if (_arena && !lit) return const SizedBox.expand();
    Widget person = CameraPreview(camera);
    if (lit && _on('Étalonnage')) {
      person = ColorFiltered(
        colorFilter: ColorFilter.matrix(
          _stageGrade(_frame!.brightness, _campColor),
        ),
        child: person,
      );
    }
    if (lit && _on('Découpe')) {
      person = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => ImageShader(
          mask,
          TileMode.clamp,
          TileMode.clamp,
          _maskMatrix(rect, mask, mirror),
          filterQuality: FilterQuality.medium,
        ),
        child: person,
      );
    }
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: portrait.width,
        height: portrait.height,
        child: Stack(
          children: [
            // Un halo discret derrière la personne : la lumière de la scène qui l'entoure.
            if (lit && _on('Halo'))
              _tinted(
                mask,
                _campColor.withValues(alpha: .5),
                18,
                mirror,
                scale: 1.02,
              ),
            Positioned.fill(child: person),
            // Le liseré du camp posé sur le contour : il recouvre le peu de pièce qui transparaît au bord.
            if (lit && rim != null && _on('Liseré'))
              _tinted(rim, _campColor.withValues(alpha: .9), 2.5, mirror),
          ],
        ),
      ),
    );
  }

  /// Le masque, à la couleur voulue et flouté : derrière la personne, il dessine le contre-jour lumineux.
  Widget _tinted(
    ui.Image mask,
    Color color,
    double blur,
    bool mirror, {
    double scale = 1,
  }) {
    return Positioned.fill(
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(mirror ? -scale : scale, scale, 1),
        child: ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: ColorFiltered(
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
            child: RawImage(
              image: mask,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
  }

  Float64List _maskMatrix(Rect rect, ui.Image mask, bool mirror) {
    final sx = rect.width / mask.width, sy = rect.height / mask.height;
    final m = Matrix4.identity()
      ..translateByDouble(rect.left + (mirror ? rect.width : 0), rect.top, 0, 1)
      ..scaleByDouble(mirror ? -sx : sx, sy, 1, 1);
    return m.storage;
  }

  /// Étalonnage « scène » : une pièce sombre est remontée (jusqu'à ×1,6), un peu de contraste,
  /// et une touche de la couleur du camp, comme sous les projecteurs.
  List<double> _stageGrade(double brightness, Color camp) {
    final gain = (115 / brightness.clamp(40, 140)).clamp(1.0, 1.6);
    const contrast = 1.08;
    final g = gain * contrast;
    final offset = -10.0;
    final r = (camp.r * 255 - 128) * .02,
        gr = (camp.g * 255 - 128) * .02,
        b = (camp.b * 255 - 128) * .02;
    return [
      g,
      0,
      0,
      0,
      offset + r,
      0,
      g,
      0,
      0,
      offset + gr,
      0,
      0,
      g,
      0,
      offset + b,
      0,
      0,
      0,
      1,
      0,
    ];
  }
}

/// Le halo d'un projecteur au-dessus de la scène et les bords assombris.
class _Spotlight extends StatelessWidget {
  const _Spotlight();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -.35),
            radius: 1.05,
            colors: [Color(0x00000000), Color(0x00000000), Color(0xB307080D)],
            stops: [0, .55, 1],
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AreneColors.night.withValues(alpha: .78),
        border: Border.all(color: AreneColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    );
  }
}

/// Interrupteur à deux choix, ivoire et neutre (D-017) ; les camps se lisent à la pastille et au nom.
class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.left,
    required this.right,
    required this.rightOn,
    required this.onChanged,
    this.dots = false,
  });

  final String left, right;
  final bool rightOn, dots;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(String label, bool selected, bool value, Color? dot) =>
        Expanded(
          child: GestureDetector(
            onTap: () => onChanged(value),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: selected ? AreneColors.ivory : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (dot != null) ...[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: dot,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? AreneColors.night : AreneColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AreneColors.night.withValues(alpha: .8),
        border: Border.all(color: AreneColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          option(left, !rightOn, false, dots ? AreneColors.campA : null),
          option(right, rightOn, true, dots ? AreneColors.campB : null),
        ],
      ),
    );
  }
}
