import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/ar_window.dart';

class ARWindowWidget extends StatefulWidget {
  final ARWindow window;
  final bool isHovered;
  final bool isGrabbed;

  const ARWindowWidget({
    super.key,
    required this.window,
    this.isHovered = false,
    this.isGrabbed = false,
  });

  @override
  State<ARWindowWidget> createState() => _ARWindowWidgetState();
}

class _ARWindowWidgetState extends State<ARWindowWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _glowAnim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _glowAnim = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _anim, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.window;
    final hovered = widget.isHovered;

    return AnimatedBuilder(
      animation: _glowAnim,
      builder: (_, child) {
        return Transform(
          // Leve tilt 3D para parecer flutuante no espaço
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // perspectiva
            ..rotateX(hovered ? 0.0 : 0.04)
            ..rotateY(hovered ? 0.0 : -0.03),
          alignment: Alignment.center,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: w.size.width,
            height: w.size.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hovered
                    ? w.accentColor
                    : w.accentColor.withOpacity(0.45),
                width: hovered ? 1.5 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: w.accentColor.withOpacity(hovered ? 0.45 * _glowAnim.value : 0.15),
                  blurRadius: hovered ? 24 : 10,
                  spreadRadius: hovered ? 2 : 0,
                ),
              ],
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.black.withOpacity(0.82),
                  Colors.black.withOpacity(0.68),
                  w.accentColor.withOpacity(0.06),
                ],
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Column(
                children: [
                  // ── Title bar ──────────────────────────────────
                  Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: w.accentColor.withOpacity(0.15),
                      border: Border(
                        bottom: BorderSide(
                          color: w.accentColor.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${w.icon}  ${w.title}',
                          style: TextStyle(
                            color: w.accentColor,
                            fontSize: 10,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const Spacer(),
                        // Status dot
                        Container(
                          width: 6, height: 6,
                          decoration: BoxDecoration(
                            color: w.accentColor.withOpacity(_glowAnim.value),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Content ────────────────────────────────────
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: w.contentLines.map((line) => Text(
                          line,
                          style: const TextStyle(
                            color: Color(0xCCFFFFFF),
                            fontSize: 10,
                            fontFamily: 'monospace',
                            letterSpacing: 0.5,
                          ),
                        )).toList(),
                      ),
                    ),
                  ),

                  // ── Bottom progress bar (decorativo) ──────────
                  Container(
                    height: 2,
                    margin: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(1),
                      gradient: LinearGradient(
                        colors: [
                          w.accentColor.withOpacity(0.2),
                          w.accentColor.withOpacity(_glowAnim.value * 0.8),
                          w.accentColor.withOpacity(0.1),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
