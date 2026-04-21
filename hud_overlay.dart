import 'package:flutter/material.dart';
import '../painters/hand_ar_painter.dart';

class HUDOverlay extends StatelessWidget {
  final String statusText;
  final HandVisualMode mode;
  final ValueChanged<HandVisualMode> onModeChanged;
  final bool handDetected;
  final bool isPinching;

  const HUDOverlay({
    super.key,
    required this.statusText,
    required this.mode,
    required this.onModeChanged,
    this.handDetected = false,
    this.isPinching = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // ── Corner brackets ─────────────────────────────────
        ..._corners(),

        // ── Top status bar ───────────────────────────────────
        Positioned(
          top: 0, left: 0, right: 0,
          child: Container(
            height: 50,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xCC000000), Colors.transparent],
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'MR MOBILE',
                  style: TextStyle(
                    color: Color(0xFF00FFC8),
                    fontSize: 11,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3,
                  ),
                ),
                const Spacer(),
                // Hand indicator dot
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 7, height: 7,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: handDetected
                        ? (isPinching ? const Color(0xFFFF3366) : const Color(0xFF00FFC8))
                        : Colors.grey,
                    shape: BoxShape.circle,
                    boxShadow: handDetected ? [
                      BoxShadow(
                        color: isPinching
                            ? const Color(0x88FF3366)
                            : const Color(0x8800FFC8),
                        blurRadius: 8,
                      ),
                    ] : [],
                  ),
                ),
                Text(
                  statusText,
                  style: const TextStyle(
                    color: Color(0xAAFFFFFF),
                    fontSize: 9,
                    fontFamily: 'monospace',
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Bottom bar: mode buttons ──────────────────────────
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: Container(
            height: 68,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0xCC000000), Colors.transparent],
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _ModeButton(
                  label: 'CYBER',
                  active: mode == HandVisualMode.cyber,
                  onTap: () => onModeChanged(HandVisualMode.cyber),
                ),
                const SizedBox(width: 12),
                _ModeButton(
                  label: 'NEON',
                  active: mode == HandVisualMode.neon,
                  onTap: () => onModeChanged(HandVisualMode.neon),
                ),
                const SizedBox(width: 12),
                _ModeButton(
                  label: 'WIRE',
                  active: mode == HandVisualMode.wire,
                  onTap: () => onModeChanged(HandVisualMode.wire),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _corners() {
    const color = Color(0x9900FFC8);
    const size = 26.0;
    const thick = 2.0;

    Widget corner({required Alignment align, required BorderRadius radius}) {
      return Align(
        alignment: align,
        child: Container(
          width: size, height: size,
          margin: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border(
              top: align == Alignment.topLeft || align == Alignment.topRight
                  ? const BorderSide(color: color, width: thick)
                  : BorderSide.none,
              bottom: align == Alignment.bottomLeft || align == Alignment.bottomRight
                  ? const BorderSide(color: color, width: thick)
                  : BorderSide.none,
              left: align == Alignment.topLeft || align == Alignment.bottomLeft
                  ? const BorderSide(color: color, width: thick)
                  : BorderSide.none,
              right: align == Alignment.topRight || align == Alignment.bottomRight
                  ? const BorderSide(color: color, width: thick)
                  : BorderSide.none,
            ),
          ),
        ),
      );
    }

    return [
      corner(align: Alignment.topLeft,     radius: const BorderRadius.only(topLeft: Radius.circular(3))),
      corner(align: Alignment.topRight,    radius: const BorderRadius.only(topRight: Radius.circular(3))),
      corner(align: Alignment.bottomLeft,  radius: const BorderRadius.only(bottomLeft: Radius.circular(3))),
      corner(align: Alignment.bottomRight, radius: const BorderRadius.only(bottomRight: Radius.circular(3))),
    ];
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ModeButton({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: active ? const Color(0x3300FFC8) : const Color(0x14FFFFFF),
          border: Border.all(
            color: active ? const Color(0xFF00FFC8) : const Color(0x4400FFC8),
            width: 1,
          ),
          boxShadow: active ? [
            const BoxShadow(color: Color(0x3300FFC8), blurRadius: 10),
          ] : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF00FFC8) : Colors.white,
            fontSize: 10,
            fontFamily: 'monospace',
            letterSpacing: 1.5,
            fontWeight: active ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
