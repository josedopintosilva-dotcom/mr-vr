import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/hand_landmark.dart';
import '../models/ar_window.dart';

enum HandVisualMode { cyber, neon, wire }

class HandARPainter extends CustomPainter {
  final HandResult? handResult;
  final List<ARWindow> windows;
  final HandVisualMode mode;
  final bool showRay;

  const HandARPainter({
    required this.handResult,
    required this.windows,
    this.mode = HandVisualMode.cyber,
    this.showRay = true,
  });

  // ── Paleta de cores por modo ──────────────────────────────────────
  Color get lineColor => switch (mode) {
    HandVisualMode.cyber => const Color(0xFF00FFC8),
    HandVisualMode.neon  => const Color(0xFFBB44FF),
    HandVisualMode.wire  => const Color(0xAAC8D8FF),
  };
  Color get tipColor => switch (mode) {
    HandVisualMode.cyber => const Color(0xFFFF3366),
    HandVisualMode.neon  => const Color(0xFFFF44FF),
    HandVisualMode.wire  => Colors.white,
  };
  Color get glowColor => switch (mode) {
    HandVisualMode.cyber => const Color(0xFF00FFC8),
    HandVisualMode.neon  => const Color(0xFFAA44FF),
    HandVisualMode.wire  => const Color(0xFF8888FF),
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (handResult == null) return;
    final hand = handResult!;
    final lms = hand.landmarks;

    // Converte landmarks normalizados → pixels
    Offset px(HandLandmark lm) =>
        Offset(lm.position.dx * size.width, lm.position.dy * size.height);

    // ── 1. Esqueleto: conexões ────────────────────────────────────
    final linePaint = Paint()
      ..color = lineColor.withOpacity(0.85)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, mode == HandVisualMode.neon ? 4 : 2);

    for (final conn in kHandConnections) {
      final a = px(lms[conn[0]]);
      final b = px(lms[conn[1]]);
      canvas.drawLine(a, b, linePaint);
    }

    // ── 2. Joints (articulações) ──────────────────────────────────
    for (int i = 0; i < lms.length; i++) {
      final p = px(lms[i]);
      final isTip = kFingertips.contains(i);
      final isWrist = i == 0;
      final r = isTip ? 6.0 : isWrist ? 5.0 : 3.5;
      final col = isTip ? tipColor : lineColor;

      // Glow
      canvas.drawCircle(
        p, r + 4,
        Paint()
          ..color = col.withOpacity(0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      // Core
      canvas.drawCircle(p, r, Paint()..color = col);
    }

    // ── 3. Raio do dedo indicador ─────────────────────────────────
    if (showRay) {
      _drawRay(canvas, size, hand);
    }

    // ── 4. Pinch visual ───────────────────────────────────────────
    if (hand.isPinching) {
      _drawPinch(canvas, size, hand);
    }
  }

  void _drawRay(Canvas canvas, Size size, HandResult hand) {
    final lms = hand.landmarks;
    Offset px(HandLandmark lm) =>
        Offset(lm.position.dx * size.width, lm.position.dy * size.height);

    final tip  = px(lms[8]); // index tip
    final base = px(lms[5]); // index MCP

    // Direção
    final dir = tip - base;
    final len = dir.distance;
    if (len < 1) return;
    final nd = dir / len;

    // Comprimento do raio
    final rayLen = math.min(size.width, size.height) * 0.6;
    final end = tip + nd * rayLen;

    // Outer glow
    final glowPaint = Paint()
      ..shader = LinearGradient(
        colors: [glowColor.withOpacity(0.7), glowColor.withOpacity(0)],
      ).createShader(Rect.fromPoints(tip, end))
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawLine(tip, end, glowPaint);

    // Inner bright core
    final corePaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.white, lineColor.withOpacity(0.5), Colors.transparent],
        stops: const [0.0, 0.3, 1.0],
      ).createShader(Rect.fromPoints(tip, end))
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(tip, end, corePaint);

    // Dot no início do raio
    canvas.drawCircle(
      tip, 5,
      Paint()
        ..color = Colors.white
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
  }

  void _drawPinch(Canvas canvas, Size size, HandResult hand) {
    final lms = hand.landmarks;
    Offset px(HandLandmark lm) =>
        Offset(lm.position.dx * size.width, lm.position.dy * size.height);

    final thumbPx = px(lms[4]);
    final indexPx = px(lms[8]);
    final mid = (thumbPx + indexPx) / 2;

    // Linha conectando polegar ↔ indicador
    canvas.drawLine(
      thumbPx, indexPx,
      Paint()
        ..color = const Color(0xAAFF3366)
        ..strokeWidth = 1.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Círculo de pinch
    canvas.drawCircle(
      mid, 18,
      Paint()
        ..color = Colors.transparent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFFF3366)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(
      mid, 18,
      Paint()
        ..color = Colors.transparent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFFF3366),
    );

    // Pulso de seleção
    canvas.drawCircle(
      mid, 24,
      Paint()
        ..color = const Color(0x33FF3366)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(HandARPainter old) =>
      old.handResult != handResult || old.mode != mode;
}
