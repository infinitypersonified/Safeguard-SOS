import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:safeguard/core/theme/app_theme.dart';
import 'package:safeguard/core/widgets/glassmorphic_container.dart';
import 'package:safeguard/features/auth/presentation/providers/auth_provider.dart';
import 'package:safeguard/features/sos/presentation/providers/sos_provider.dart';
import 'package:safeguard/features/location/presentation/providers/location_provider.dart';

class SOSScreen extends ConsumerStatefulWidget {
  const SOSScreen({super.key});

  @override
  ConsumerState<SOSScreen> createState() => _SOSScreenState();
}

class _SOSScreenState extends ConsumerState<SOSScreen> {
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;

  @override
  void initState() {
    super.initState();
    _checkCooldown();
    _startCooldownTimer();
  }

  void _checkCooldown() {
    final sosNotifier = ref.read(sosProvider.notifier);
    if (!sosNotifier.canSendAlert()) {
      _cooldownSeconds = 30;
    }
  }

  void _startCooldownTimer() {
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final sosNotifier = ref.read(sosProvider.notifier);
      sosNotifier.updateCooldown();

      setState(() {
        _cooldownSeconds = sosNotifier.canSendAlert() ? 0 : 30;
      });
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleSOS() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    final sosNotifier = ref.read(sosProvider.notifier);
    final locationNotifier = ref.read(locationProvider.notifier);

    if (!sosNotifier.canSendAlert()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait before sending another alert'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    var locationState = ref.read(locationProvider);

    if (locationState.currentLocation == null) {
      final hasPermission = await locationNotifier.checkPermission();

      if (!mounted) return;
      if (!hasPermission) {
        await _showLocationPermissionDialog();
        return;
      }

      final location = await locationNotifier.getCurrentLocation();

      if (!mounted) return;
      if (location == null) {
        await _showLocationErrorDialog();
        return;
      }

      locationState = ref.read(locationProvider);
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber, color: AppColors.error),
            SizedBox(width: 8),
            Text('Confirm SOS'),
          ],
        ),
        content: const Text(
          'This will send your current location and details to all administrators. '
          'Only use this in genuine emergencies.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('Send SOS'),
          ),
        ],
      ),
    );

    // ✅ FINAL FIX APPLIED HERE
    if (confirmed == true) {
      final location = await locationNotifier.getCurrentLocation();

      if (!mounted) return;
      if (location == null) {
        await _showLocationErrorDialog();
        return;
      }

      final success = await sosNotifier.sendSOSAlert(
        userId: user.id,
        userName: user.fullName,
        userEmail: user.email,
        matricNumber: user.matricNumber,
        phoneNumber: user.phoneNumber,
        bloodType: user.bloodType,
        allergies: user.allergies,
        ongoingSickness: user.ongoingSickness,
        latitude: location.latitude,
        longitude: location.longitude,
      );

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('SOS Alert sent! Help is on the way.'),
              ],
            ),
            backgroundColor: AppColors.success,
          ),
        );
      } else {
        final error = ref.read(sosProvider).error;

        if (error != null &&
            (error.toLowerCase().contains('location') ||
                error.toLowerCase().contains('permission') ||
                error.toLowerCase().contains('gps'))) {
          await _showLocationErrorDialog();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error ?? 'Failed to send SOS'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _showLocationPermissionDialog() async {
    final locationNotifier = ref.read(locationProvider.notifier);

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.location_off, color: AppColors.warning, size: 48),
        title: const Text('Location Access Required'),
        content: const Text(
          'To send an SOS alert, we need access to your location.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              locationNotifier.openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _showLocationErrorDialog() async {
    final locationNotifier = ref.read(locationProvider.notifier);

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.location_searching, color: AppColors.warning, size: 48),
        title: const Text('Location Error'),
        content: const Text('Unable to get your location.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              locationNotifier.openSettings();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sosState = ref.watch(sosProvider);
    final locationState = ref.watch(locationProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: GestureDetector(
            onTap: sosState.isSendingAlert || _cooldownSeconds > 0
                ? null
                : _handleSOS,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.error,
              ),
              child: Center(
                child: sosState.isSendingAlert
                    ? const CircularProgressIndicator(color: Colors.white)
                    : _cooldownSeconds > 0
                        ? Text(
                            '${_cooldownSeconds}s',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : const Text(
                            'SOS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}