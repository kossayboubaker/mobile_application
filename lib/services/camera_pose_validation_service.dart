import 'package:camera/camera.dart';
import 'package:flutter/services.dart';

class CameraPoseValidationService {
  static const MethodChannel _channel = MethodChannel(
    'sport_energy/camera_pose',
  );

  Future<String?> validateStandingPose(String imagePath) {
    return _channel.invokeMethod<String>('validateStandingPose', {
      'imagePath': imagePath,
    });
  }

  Future<void> startLivePose() {
    return _channel.invokeMethod<void>('startLivePose');
  }

  Future<Map<String, Object?>?> processLivePoseFrame(
    CameraImage image, {
    required int rotationDegrees,
  }) async {
    if (image.planes.length != 3) {
      throw StateError(
        'Le format vidéo de la caméra n’est pas pris en charge.',
      );
    }

    final bytes = _toNv21(image);
    final result = await _channel
        .invokeMapMethod<Object?, Object?>('processLivePoseFrame', {
          'bytes': bytes,
          'width': image.width,
          'height': image.height,
          'rotationDegrees': rotationDegrees,
        });
    if (result == null) return null;
    return Map<String, Object?>.from(result);
  }

  Future<void> stopLivePose() {
    return _channel.invokeMethod<void>('stopLivePose');
  }

  static Uint8List _toNv21(CameraImage image) {
    final width = image.width;
    final height = image.height;
    if (width <= 0 ||
        height <= 0 ||
        width.isOdd ||
        height.isOdd ||
        image.planes.length != 3) {
      throw StateError('Le format vidéo de la caméra n’est pas pris en charge.');
    }

    final output = Uint8List(width * height * 3 ~/ 2);
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];
    final uPixelStride = uPlane.bytesPerPixel ?? 1;
    final vPixelStride = vPlane.bytesPerPixel ?? 1;
    _validatePlane(yPlane, width, height, 1);
    _validatePlane(uPlane, width ~/ 2, height ~/ 2, uPixelStride);
    _validatePlane(vPlane, width ~/ 2, height ~/ 2, vPixelStride);
    var outputIndex = 0;

    for (var row = 0; row < height; row++) {
      final rowOffset = row * yPlane.bytesPerRow;
      for (var column = 0; column < width; column++) {
        output[outputIndex++] = yPlane.bytes[rowOffset + column];
      }
    }

    for (var row = 0; row < height ~/ 2; row++) {
      final uRowOffset = row * uPlane.bytesPerRow;
      final vRowOffset = row * vPlane.bytesPerRow;
      for (var column = 0; column < width ~/ 2; column++) {
        final uIndex = uRowOffset + column * uPixelStride;
        final vIndex = vRowOffset + column * vPixelStride;
        output[outputIndex++] = vPlane.bytes[vIndex];
        output[outputIndex++] = uPlane.bytes[uIndex];
      }
    }
    return output;
  }

  static void _validatePlane(
    Plane plane,
    int width,
    int height,
    int pixelStride,
  ) {
    final lastByte =
        (height - 1) * plane.bytesPerRow + (width - 1) * pixelStride;
    if (plane.bytesPerRow <= 0 ||
        pixelStride <= 0 ||
        lastByte < 0 ||
        lastByte >= plane.bytes.length) {
      throw StateError('Les plans de l’image caméra sont incomplets.');
    }
  }
}
