import 'package:flutter/material.dart';

/// 21 landmarks da mão (MediaPipe / MLKit layout)
class HandLandmark {
  final int index;
  final Offset position; // posição normalizada 0.0–1.0
  final double z;        // profundidade relativa

  const HandLandmark({
    required this.index,
    required this.position,
    this.z = 0,
  });
}

class HandResult {
  final List<HandLandmark> landmarks;
  final bool isLeftHand;

  const HandResult({required this.landmarks, this.isLeftHand = false});

  HandLandmark get wrist      => landmarks[0];
  HandLandmark get thumbTip   => landmarks[4];
  HandLandmark get indexMcp   => landmarks[5];
  HandLandmark get indexTip   => landmarks[8];
  HandLandmark get middleTip  => landmarks[12];
  HandLandmark get ringTip    => landmarks[16];
  HandLandmark get pinkyTip   => landmarks[20];

  /// Distância entre dedão e indicador (pinch)
  double get pinchDistance {
    final t = thumbTip.position;
    final i = indexTip.position;
    return (t - i).distance;
  }

  bool get isPinching => pinchDistance < 0.06;

  /// Ponto médio do pinch
  Offset get pinchMidpoint {
    return (thumbTip.position + indexTip.position) / 2;
  }

  /// Direção do raio saindo do dedo indicador
  Offset get indexRayDirection {
    final base = indexMcp.position;
    final tip  = indexTip.position;
    final dir  = tip - base;
    final len  = dir.distance;
    if (len == 0) return const Offset(0, -1);
    return dir / len;
  }
}

/// Conexões do esqueleto da mão (pares de índices)
const List<List<int>> kHandConnections = [
  // Polegar
  [0, 1], [1, 2], [2, 3], [3, 4],
  // Indicador
  [0, 5], [5, 6], [6, 7], [7, 8],
  // Médio
  [9, 10], [10, 11], [11, 12],
  // Anelar
  [13, 14], [14, 15], [15, 16],
  // Mínimo
  [17, 18], [18, 19], [19, 20],
  // Palma
  [0, 17], [5, 9], [9, 13], [13, 17], [5, 0],
];

const List<int> kFingertips = [4, 8, 12, 16, 20];
