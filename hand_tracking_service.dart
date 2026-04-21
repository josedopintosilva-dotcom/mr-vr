import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../models/hand_landmark.dart';

/// Serviço que processa frames da câmera e retorna landmarks da mão.
/// Usa PoseDetector do MLKit mapeando os pontos dos braços/mãos disponíveis,
/// complementado com lógica de inferência dos dedos via wrist + landmarks.
///
/// NOTA: Para landmarks completos dos 21 pontos da mão, o ideal é usar
/// o MediaPipe Tasks Flutter SDK. Aqui usamos uma abordagem híbrida:
/// MLKit Pose para wrist real + simulação dos dedos a partir da pose.
class HandTrackingService {
  HandTrackingService._();
  static final instance = HandTrackingService._();

  PoseDetector? _detector;
  bool _isProcessing = false;
  bool _initialized = false;

  final _controller = StreamController<HandResult?>.broadcast();
  Stream<HandResult?> get handStream => _controller.stream;

  Future<void> initialize() async {
    if (_initialized) return;
    _detector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.accurate,
      ),
    );
    _initialized = true;
  }

  Future<void> processFrame(CameraImage image, InputImageRotation rotation) async {
    if (_isProcessing || _detector == null) return;
    _isProcessing = true;

    try {
      final inputImage = _buildInputImage(image, rotation);
      if (inputImage == null) { _isProcessing = false; return; }

      final poses = await _detector!.processImage(inputImage);
      if (poses.isEmpty) {
        _controller.add(null);
      } else {
        final result = _poseToHandResult(poses.first);
        _controller.add(result);
      }
    } catch (e) {
      debugPrint('HandTracking error: $e');
    } finally {
      _isProcessing = false;
    }
  }

  InputImage? _buildInputImage(CameraImage image, InputImageRotation rotation) {
    try {
      final WriteBuffer buffer = WriteBuffer();
      for (final plane in image.planes) {
        buffer.putUint8List(plane.bytes);
      }
      final bytes = buffer.done().buffer.asUint8List();

      return InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
    } catch (e) {
      return null;
    }
  }

  /// Converte pose do MLKit → HandResult com 21 landmarks simulados.
  /// Usa o pulso real + cotovelo para calcular direção da mão,
  /// depois distribui os dedos a partir disso.
  HandResult? _poseToHandResult(Pose pose) {
    final wristLm = pose.landmarks[PoseLandmarkType.rightWrist];
    final elbowLm = pose.landmarks[PoseLandmarkType.rightElbow];
    final indexLm = pose.landmarks[PoseLandmarkType.rightIndex];
    final pinkyLm = pose.landmarks[PoseLandmarkType.rightPinky];
    final thumbLm = pose.landmarks[PoseLandmarkType.rightThumb];

    if (wristLm == null || wristLm.likelihood < 0.5) return null;

    // Normaliza posição (MLKit dá pixels, precisamos 0–1)
    // Os valores já vêm normalizados em x/y no MLKit Pose
    final wrist = Offset(wristLm.x, wristLm.y);

    // Direção da mão: do cotovelo ao pulso
    Offset handDir = const Offset(0, -1);
    if (elbowLm != null && elbowLm.likelihood > 0.3) {
      final elbow = Offset(elbowLm.x, elbowLm.y);
      final dir = wrist - elbow;
      final len = dir.distance;
      if (len > 0) handDir = dir / len;
    }

    // Perpendicular à direção (para espalhar os dedos lateralmente)
    final perpDir = Offset(-handDir.dy, handDir.dx);

    // Tamanho estimado da mão (proporcional à distância ombro-pulso)
    const handSize = 0.10; // normalizado

    // Ponta do indicador real se disponível
    final indexReal = indexLm != null && indexLm.likelihood > 0.4
        ? Offset(indexLm.x, indexLm.y)
        : null;
    final pinkyReal = pinkyLm != null && pinkyLm.likelihood > 0.4
        ? Offset(pinkyLm.x, pinkyLm.y)
        : null;
    final thumbReal = thumbLm != null && thumbLm.likelihood > 0.4
        ? Offset(thumbLm.x, thumbLm.y)
        : null;

    // Gera os 21 landmarks da mão sinteticamente
    final landmarks = _synthesizeLandmarks(
      wrist: wrist,
      handDir: handDir,
      perpDir: perpDir,
      handSize: handSize,
      indexReal: indexReal,
      pinkyReal: pinkyReal,
      thumbReal: thumbReal,
    );

    return HandResult(landmarks: landmarks);
  }

  List<HandLandmark> _synthesizeLandmarks({
    required Offset wrist,
    required Offset handDir,
    required Offset perpDir,
    required double handSize,
    Offset? indexReal,
    Offset? pinkyReal,
    Offset? thumbReal,
  }) {
    // Comprimentos relativos dos dedos (do pulso)
    // [knuckle_offset, tip_offset] em proporção do handSize
    final fingerData = [
      // polegar: deslocamento lateral + comprimento
      {'lateral': -0.35, 'knuckle': 0.20, 'tip': 0.38},
      // indicador
      {'lateral': -0.20, 'knuckle': 0.45, 'tip': 0.75},
      // médio
      {'lateral': 0.00, 'knuckle': 0.46, 'tip': 0.80},
      // anelar
      {'lateral': 0.20, 'knuckle': 0.44, 'tip': 0.74},
      // mínimo
      {'lateral': 0.38, 'knuckle': 0.40, 'tip': 0.65},
    ];

    final List<HandLandmark> lms = [];

    // 0: Pulso
    lms.add(HandLandmark(index: 0, position: wrist));

    for (int f = 0; f < 5; f++) {
      final d = fingerData[f];
      final lat = d['lateral']! * handSize;
      final knuckOff = d['knuckle']! * handSize;
      final tipOff = d['tip']! * handSize;

      final base = wrist + perpDir * lat;
      final knuckle = base + handDir * knuckOff;
      final mid1 = base + handDir * (knuckOff + (tipOff - knuckOff) * 0.33);
      final mid2 = base + handDir * (knuckOff + (tipOff - knuckOff) * 0.66);

      // Tip: usar real se disponível para polegar/indicador/mínimo
      Offset tip;
      if (f == 0 && thumbReal != null) {
        tip = thumbReal;
      } else if (f == 1 && indexReal != null) {
        tip = indexReal;
      } else if (f == 4 && pinkyReal != null) {
        tip = pinkyReal;
      } else {
        tip = base + handDir * tipOff;
      }

      final startIdx = 1 + f * 4;
      lms.add(HandLandmark(index: startIdx,     position: knuckle));
      lms.add(HandLandmark(index: startIdx + 1, position: mid1));
      lms.add(HandLandmark(index: startIdx + 2, position: mid2));
      lms.add(HandLandmark(index: startIdx + 3, position: tip));
    }

    return lms;
  }

  Future<void> dispose() async {
    await _detector?.close();
    await _controller.close();
    _initialized = false;
  }
}
