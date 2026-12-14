import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../../core/location/current_location_service.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/attendance_provider.dart';

class AttendanceScannerScreen extends StatefulWidget {
  const AttendanceScannerScreen({super.key, required this.accessToken});

  final String accessToken;

  @override
  State<AttendanceScannerScreen> createState() =>
      _AttendanceScannerScreenState();
}

class _AttendanceScannerScreenState extends State<AttendanceScannerScreen> {
  final _scannerController = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final _locationService = const CurrentLocationService();

  bool _isProcessing = false;
  bool _isLocating = false;
  bool _isSuccess = false;
  String? _localError;

  @override
  void initState() {
    super.initState();
    context.read<AttendanceProvider>().reset();
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing || _isSuccess) {
      return;
    }

    String? qrToken;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value != null && value.isNotEmpty) {
        qrToken = value;
        break;
      }
    }
    if (qrToken == null) {
      return;
    }

    setState(() {
      _isProcessing = true;
      _isLocating = true;
      _localError = null;
    });
    await _scannerController.stop();

    try {
      final position = await _locationService.getCurrentPosition();
      if (!mounted) {
        return;
      }
      setState(() => _isLocating = false);

      final success = await context
          .read<AttendanceProvider>()
          .registerAttendance(
            qrToken: qrToken,
            latitude: position.latitude,
            longitude: position.longitude,
            accessToken: widget.accessToken,
          );
      if (!mounted) {
        return;
      }

      setState(() {
        _isSuccess = success;
        _isProcessing = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLocating = false;
        _isProcessing = false;
        _localError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _retry() async {
    context.read<AttendanceProvider>().reset();
    setState(() {
      _isProcessing = false;
      _isLocating = false;
      _localError = null;
    });
    await _scannerController.start();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AttendanceProvider>();

    if (_isSuccess && provider.wasSuccessful) {
      return _AttendanceSuccess(onDone: () => Navigator.of(context).pop(true));
    }

    final errorMessage = _localError ?? provider.errorMessage;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Escanear asistencia'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [_TorchButton(controller: _scannerController)],
      ),
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _scannerController,
              onDetect: _onDetect,
              errorBuilder: (_, _) => const _CameraError(),
            ),
            const _ScannerOverlay(),
            if (!_isProcessing && errorMessage == null)
              const Positioned(
                left: 24,
                right: 24,
                bottom: 32,
                child: _InstructionCard(),
              ),
            if (_isProcessing)
              Positioned.fill(
                child: _ProcessingOverlay(
                  message: _isLocating
                      ? 'Confirmando tu ubicación...'
                      : 'Registrando asistencia...',
                ),
              ),
            if (!_isProcessing && errorMessage != null)
              Positioned(
                left: 20,
                right: 20,
                bottom: 24,
                child: _ErrorCard(message: errorMessage, onRetry: _retry),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScannerOverlay extends StatelessWidget {
  const _ScannerOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 260,
          height: 260,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white, width: 3),
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
    );
  }
}

class _InstructionCard extends StatelessWidget {
  const _InstructionCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Text(
        'Ubicá el QR del docente dentro del recuadro. Al detectarlo validaremos tu ubicación.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white, height: 1.35),
      ),
    );
  }
}

class _ProcessingOverlay extends StatelessWidget {
  const _ProcessingOverlay({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.72),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 18),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'No cierres esta pantalla.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 42,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            key: const Key('retryAttendanceScanButton'),
            onPressed: onRetry,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            label: const Text('Escanear de nuevo'),
          ),
        ],
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.no_photography_outlined,
                color: Colors.white,
                size: 58,
              ),
              SizedBox(height: 16),
              Text(
                'No pudimos acceder a la cámara. Revisá el permiso de cámara en Ajustes.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TorchButton extends StatelessWidget {
  const _TorchButton({required this.controller});

  final MobileScannerController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (_, state, _) {
        if (!state.isInitialized ||
            !state.isRunning ||
            state.torchState == TorchState.unavailable) {
          return const SizedBox.shrink();
        }
        return IconButton(
          tooltip: 'Linterna',
          onPressed: controller.toggleTorch,
          icon: Icon(
            state.torchState == TorchState.on
                ? Icons.flash_on_rounded
                : Icons.flash_off_rounded,
          ),
        );
      },
    );
  }
}

class _AttendanceSuccess extends StatelessWidget {
  const _AttendanceSuccess({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: AppColors.success,
                      size: 66,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    '¡Asistencia registrada!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Tu QR y ubicación fueron validados correctamente.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    key: const Key('finishAttendanceButton'),
                    onPressed: onDone,
                    child: const Text('Volver al inicio'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
