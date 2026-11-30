import 'dart:async';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

/// Ce que le détourage dit d'une image : la personne, son contour et les mesures du coach studio.
class PersonFrame {
  PersonFrame({
    required this.mask,
    required this.rim,
    required this.coverage,
    required this.centerX,
    required this.top,
    required this.brightness,
  });

  /// La personne : blanc, opacité = appartenance à la personne, bord serré et adouci.
  final ui.Image mask;

  /// La bande du contour, où se pose le liseré lumineux du camp.
  final ui.Image rim;

  /// Part de l'image occupée par la personne, de 0 à 1.
  final double coverage;

  /// Centre horizontal de la personne, de 0 à 1 (image redressée, sans effet miroir).
  final double centerX;

  /// Haut de la tête, de 0 (bord haut) à 1.
  final double top;

  /// Luminosité moyenne de l'image, de 0 à 255.
  final double brightness;

  void dispose() {
    mask.dispose();
    rim.dispose();
  }
}

/// Détoure la personne filmée. Le calcul se fait côté Android (StudioSegmenter.kt, ML Kit), qui
/// renvoie des images prêtes à afficher ; une seule image à la fois, les autres sont ignorées.
class PersonSegmenter {
  static const _channel = MethodChannel('arene/studio');
  bool _busy = false;

  static const _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  Future<PersonFrame?> process(
    CameraImage image,
    CameraDescription camera,
    DeviceOrientation orientation,
  ) async {
    if (_busy || image.planes.length != 1) return null;
    _busy = true;
    try {
      final compensation = _orientations[orientation] ?? 0;
      final degrees = camera.lensDirection == CameraLensDirection.front
          ? (camera.sensorOrientation + compensation) % 360
          : (camera.sensorOrientation - compensation + 360) % 360;
      final result = await _channel.invokeMapMethod<String, Object?>(
        'segment',
        {
          'bytes': image.planes.first.bytes,
          'width': image.width,
          'height': image.height,
          'rotation': degrees,
        },
      );
      if (result == null) return null;
      final w = result['width']! as int, h = result['height']! as int;
      final mask = await _decode(result['person']! as Uint8List, w, h);
      final rim = await _decode(result['rim']! as Uint8List, w, h);
      return PersonFrame(
        mask: mask,
        rim: rim,
        coverage: (result['coverage']! as num).toDouble(),
        centerX: (result['centerX']! as num).toDouble(),
        top: (result['top']! as num).toDouble(),
        brightness: (result['brightness']! as num).toDouble(),
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> close() => _channel.invokeMethod('reset');

  static Future<ui.Image> _decode(Uint8List rgba, int w, int h) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba,
      w,
      h,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    return completer.future;
  }
}
