import 'dart:async';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

class ConnectivityService extends GetxService {
  final Rx<ConnectivityResult> _connectionStatus = ConnectivityResult.none.obs;
  final RxBool isConnected = true.obs;
  
  late StreamSubscription<ConnectivityResult> _subscription;
  
  ConnectivityResult get connectionStatus => _connectionStatus.value;
  
  Future<ConnectivityService> init() async {
    _initConnectivity();
    _subscription = Connectivity().onConnectivityChanged.listen(_updateConnectionStatus);
    return this;
  }
  
  @override
  void onClose() {
    _subscription.cancel();
    super.onClose();
  }
  
  Future<void> _initConnectivity() async {
    late ConnectivityResult result;
    try {
      result = await Connectivity().checkConnectivity();
    } catch (e) {
      print('Connectivity error: $e');
      return;
    }
    
    return _updateConnectionStatus(result);
  }
  
  Future<void> _updateConnectionStatus(ConnectivityResult result) async {
    _connectionStatus.value = result;
    isConnected.value = result != ConnectivityResult.none;
    
    if (!isConnected.value) {
      // Jika tidak ada koneksi dan bukan di SplashScreen, tampilkan NoConnectionView
      if (Get.currentRoute != '/splash') {
        Get.dialog(
          NoConnectionDialog(),
          barrierDismissible: false,
        );
      }
    } else {
      // Jika koneksi kembali dan ada dialog NoConnection, tutup dialog
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }
    }
  }
  
  Future<bool> checkConnectivity() async {
    final result = await Connectivity().checkConnectivity();
    isConnected.value = result != ConnectivityResult.none;
    return isConnected.value;
  }
}

class NoConnectionDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false,
      child: Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 64,
                color: Colors.grey.shade700,
              ),
              const SizedBox(height: 16),
              Text(
                'Tidak Ada Koneksi Internet',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade800,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'FloodAware membutuhkan koneksi internet untuk memantau data banjir secara real-time',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () async {
                  final connectivityService = Get.find<ConnectivityService>();
                  final isConnected = await connectivityService.checkConnectivity();
                  if (isConnected) {
                    Get.back();
                  }
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
                style: ElevatedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.blue.shade700,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}