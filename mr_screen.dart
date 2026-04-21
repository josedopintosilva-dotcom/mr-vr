import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/ar_window.dart';
import '../models/hand_landmark.dart';
import '../painters/hand_ar_painter.dart';
import '../services/hand_tracking_service.dart';
import '../widgets/ar_window_widget.dart';
import '../widgets/hud_overlay.dart';

class MRScreen extends StatefulWidget {
  const MRScreen({super.key});

  @override
  State<MRScreen> createState() => _MRScreenState();
}

class _MRScreenState extends State<MRScreen> with WidgetsBindingObserver {
  // ── Camera ────────────────────────────────────────────────────────
  CameraController? _cameraCtrl;
  List<CameraDescription> _cameras = [];
  bool _cameraReady = false;

  // ── Hand tracking ─────────────────────────────────────────────────
  HandResult? _handResult;
  StreamSubscription? _handSub;
  bool _handDetected = false;

  // ── AR Windows ────────────────────────────────────────────────────
  late List<ARWindow> _windows;
  ARWindow? _grabbedWindow;
  Offset _grabOffset = Offset.zero;

  // ── State ─────────────────────────────────────────────────────────
  HandVisualMode _mode = HandVisualMode.cyber;
  String _statusText = 'APONTE A CÂMERA PARA SUA MÃO';
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _windows = ARWindow.defaults();
    _initCamera();
  }

  // ── Camera init ───────────────────────────────────────────────────
  Future<void> _initCamera() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      setState(() { _permissionDenied = true; });
      return;
    }

    _cameras = await availableCameras();
    if (_cameras.isEmpty) return;

    // Preferir câmera traseira
    CameraDescription cam = _cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => _cameras.first,
    );

    _cameraCtrl = CameraController(
      cam,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );

    await _cameraCtrl!.initialize();
    if (!mounted) return;

    await HandTrackingService.instance.initialize();

    _handSub = HandTrackingService.instance.handStream.listen((result) {
      if (!mounted) return;
      setState(() {
        _handResult = result;
        _handDetected = result != null;
        if (result == null) {
          _statusText = 'APONTE A CÂMERA PARA SUA MÃO';
          _grabbedWindow = null;
        } else if (result.isPinching) {
          _statusText = 'PINCH — SEGURE PARA MOVER';
          _handleWindowGrab(result);
        } else {
          _statusText = 'MÃO DETECTADA';
          _updateWindowHover(result);
          _grabbedWindow = null;
        }
      });
    });

    // Rotation baseado na câmera
    final rotation = _rotationFromSensor(cam.sensorOrientation);

    await _cameraCtrl!.startImageStream((image) {
      HandTrackingService.instance.processFrame(image, rotation);
    });

    setState(() { _cameraReady = true; });
  }

  InputImageRotation _rotationFromSensor(int sensorOrientation) {
    switch (sensorOrientation) {
      case 90:  return InputImageRotation.rotation90deg;
      case 180: return InputImageRotation.rotation180deg;
      case 270: return InputImageRotation.rotation270deg;
      default:  return InputImageRotation.rotation0deg;
    }
  }

  // ── Window interaction ────────────────────────────────────────────
  void _updateWindowHover(HandResult hand) {
    if (!mounted) return;
    final size = MediaQuery.of(context).size;

    // Ray endpoint
    final rayEnd = _calcRayEnd(hand, size);

    for (final w in _windows) {
      w.isHovered = rayEnd != null && w.hitTest(rayEnd, size);
    }
  }

  void _handleWindowGrab(HandResult hand) {
    if (!mounted) return;
    final size = MediaQuery.of(context).size;
    final rayEnd = _calcRayEnd(hand, size);

    if (_grabbedWindow == null && rayEnd != null) {
      // Tentar pegar janela
      for (int i = _windows.length - 1; i >= 0; i--) {
        if (_windows[i].hitTest(rayEnd, size)) {
          _grabbedWindow = _windows[i];
          final r = _windows[i].screenRect(size);
          _grabOffset = rayEnd - r.topLeft;
          break;
        }
      }
    }

    if (_grabbedWindow != null && rayEnd != null) {
      final newX = (rayEnd.dx - _grabOffset.dx) / size.width;
      final newY = (rayEnd.dy - _grabOffset.dy) / size.height;
      _grabbedWindow!.position = Offset(
        newX.clamp(0.0, 1.0 - _grabbedWindow!.size.width / size.width),
        newY.clamp(0.0, 1.0 - _grabbedWindow!.size.height / size.height),
      );
    }
  }

  Offset? _calcRayEnd(HandResult hand, Size size) {
    final lms = hand.landmarks;
    if (lms.length < 9) return null;

    final tip  = Offset(lms[8].position.dx * size.width,  lms[8].position.dy * size.height);
    final base = Offset(lms[5].position.dx * size.width,  lms[5].position.dy * size.height);
    final dir  = tip - base;
    final len  = dir.distance;
    if (len < 1) return null;
    final nd   = dir / len;
    return tip + nd * (size.shortestSide * 0.55);
  }

  // ── Build ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_permissionDenied) return _buildPermissionDenied();
    if (!_cameraReady) return _buildLoading();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── 1. Camera background ──────────────────────────
          CameraPreview(_cameraCtrl!),

          // ── 2. Scanlines overlay ──────────────────────────
          _buildScanlines(),

          // ── 3. AR Windows ────────────────────────────────
          ..._buildWindowWidgets(),

          // ── 4. Hand skeleton + ray (CustomPainter) ───────
          CustomPaint(
            painter: HandARPainter(
              handResult: _handResult,
              windows: _windows,
              mode: _mode,
            ),
          ),

          // ── 5. HUD ────────────────────────────────────────
          HUDOverlay(
            statusText: _statusText,
            mode: _mode,
            onModeChanged: (m) => setState(() => _mode = m),
            handDetected: _handDetected,
            isPinching: _handResult?.isPinching ?? false,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildWindowWidgets() {
    return _windows.map((w) {
      return AnimatedPositioned(
        duration: const Duration(milliseconds: 50),
        left: w.position.dx * MediaQuery.of(context).size.width,
        top:  w.position.dy * MediaQuery.of(context).size.height,
        child: ARWindowWidget(
          window: w,
          isHovered: w.isHovered,
          isGrabbed: w == _grabbedWindow,
        ),
      );
    }).toList();
  }

  Widget _buildScanlines() {
    return IgnorePointer(
      child: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: NetworkImage(''), // placeholder
            repeat: ImageRepeat.repeat,
          ),
        ),
        foregroundDecoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0x0500FFC8),
              Colors.transparent,
              Color(0x0500FFC8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return const Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF00FFC8)),
            SizedBox(height: 20),
            Text(
              'INICIANDO MR MOBILE...',
              style: TextStyle(
                color: Color(0xFF00FFC8),
                fontFamily: 'monospace',
                letterSpacing: 3,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionDenied() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.camera_alt, color: Color(0xFF00FFC8), size: 48),
            const SizedBox(height: 16),
            const Text(
              'PERMISSÃO DE CÂMERA NECESSÁRIA',
              style: TextStyle(color: Color(0xFF00FFC8), fontFamily: 'monospace', letterSpacing: 2, fontSize: 11),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => openAppSettings(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF00FFC8)),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'ABRIR CONFIGURAÇÕES',
                  style: TextStyle(color: Color(0xFF00FFC8), fontFamily: 'monospace', letterSpacing: 2, fontSize: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _handSub?.cancel();
    _cameraCtrl?.dispose();
    HandTrackingService.instance.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraCtrl == null || !_cameraCtrl!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _cameraCtrl?.stopImageStream();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }
}
