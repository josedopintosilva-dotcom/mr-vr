import 'package:flutter/material.dart';

enum WindowType { system, map, audio, radar }

class ARWindow {
  final String id;
  final String title;
  final String icon;
  final List<String> contentLines;
  final Color accentColor;
  final WindowType type;

  /// Posição normalizada na tela (0.0–1.0)
  Offset position;

  /// Tamanho em pixels lógicos
  final Size size;

  bool isHovered;
  bool isGrabbed;
  double opacity;

  ARWindow({
    required this.id,
    required this.title,
    required this.icon,
    required this.contentLines,
    required this.accentColor,
    required this.type,
    required this.position,
    this.size = const Size(190, 120),
    this.isHovered = false,
    this.isGrabbed = false,
    this.opacity = 0.85,
  });

  Rect screenRect(Size screenSize) {
    return Rect.fromLTWH(
      position.dx * screenSize.width,
      position.dy * screenSize.height,
      size.width,
      size.height,
    );
  }

  bool hitTest(Offset point, Size screenSize) {
    return screenRect(screenSize).contains(point);
  }

  static List<ARWindow> defaults() => [
    ARWindow(
      id: 'system',
      title: 'SISTEMA',
      icon: '⚙',
      contentLines: ['CPU: 34%', 'RAM: 2.1 GB', 'Bateria: 87%'],
      accentColor: const Color(0xFF00FFC8),
      type: WindowType.system,
      position: const Offset(0.60, 0.10),
    ),
    ARWindow(
      id: 'map',
      title: 'MAPA AR',
      icon: '◈',
      contentLines: ['GPS: ATIVO', '23.55°S  46.63°W', 'Alt: 812m'],
      accentColor: const Color(0xFF4488FF),
      type: WindowType.map,
      position: const Offset(0.04, 0.10),
    ),
    ARWindow(
      id: 'audio',
      title: 'ÁUDIO',
      icon: '♪',
      contentLines: ['► Synthwave Mix', '━━━●────  2:34', '🔊 Volume: 80%'],
      accentColor: const Color(0xFFFF44AA),
      type: WindowType.audio,
      position: const Offset(0.06, 0.60),
    ),
    ARWindow(
      id: 'radar',
      title: 'RADAR',
      icon: '◉',
      contentLines: ['Obj detectado', 'Distância: 1.2m', 'Status: OK'],
      accentColor: const Color(0xFFFFAA00),
      type: WindowType.radar,
      position: const Offset(0.58, 0.58),
    ),
  ];
}
