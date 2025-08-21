import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';
import 'notification_service.dart';
import 'dart:io' show Platform;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:permission_handler/permission_handler.dart';

class FloodMonitoringService extends GetxService {
  final DatabaseReference _database = FirebaseDatabase.instance.ref();
  late DatabaseReference _sensorRef;
  late DatabaseReference _alertConfigRef;
  late DatabaseReference _maintenanceRef;
  
  // Timer untuk maintenance check
  Timer? _maintenanceTimer;

  // Observable variables
  final RxBool isMonitoring = false.obs;
  final RxString currentStatus = 'AMAN'.obs;
  final RxDouble currentDistance = 0.0.obs;
  final RxBool currentLogic = true.obs;
  
  // Alert thresholds
  final RxMap<String, double> alertThresholds = <String, double>{}.obs;

  String? lastStatus;
  
  @override
  void onInit() {
    super.onInit();
    _sensorRef = _database.child('sensor_data/sensor_data');
    _alertConfigRef = _database.child('alert_config');
    _maintenanceRef = _database.child('maintenance');
    
    _loadAlertConfig();
    _startMonitoring();
    _initializeMaintenanceSystem();
  }

  @override
  void onClose() {
    _maintenanceTimer?.cancel();
    super.onClose();
  }
  
  // Load alert configuration
  Future<void> _loadAlertConfig() async {
    try {
      final snapshot = await _alertConfigRef.get();
      if (snapshot.exists) {
        final data = Map<String, dynamic>.from(snapshot.value as Map);
        alertThresholds.assignAll({
          'aman': (data['aman'] ?? 100).toDouble(),
          'peringatan': (data['peringatan'] ?? 70).toDouble(),
          'siaga1': (data['siaga1'] ?? 50).toDouble(),
          'bahaya': (data['bahaya'] ?? 30).toDouble(),
        });
      }
    } catch (e) {
      print('Error loading alert config: $e');
    }
  }

  // Fungsi untuk mendapatkan atau membuat device ID
  Future<String> _getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    const String deviceIdKey = 'device_id';
  
    // Cek apakah device ID sudah ada di local storage
    String? deviceId = prefs.getString(deviceIdKey);
    
    if (deviceId == null) {
      // Jika belum ada, buat device ID baru
      final deviceInfo = DeviceInfoPlugin();
      
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        // PERBAIKAN: Hapus karakter yang tidak diizinkan Firebase
        String cleanId = androidInfo.id.replaceAll(RegExp(r'[.#$\[\]]'), '_');
        String cleanDevice = androidInfo.device.replaceAll(RegExp(r'[.#$\[\]]'), '_');
        deviceId = '${cleanId}_${cleanDevice}_${DateTime.now().millisecondsSinceEpoch}';
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        String cleanIdentifier = (iosInfo.identifierForVendor ?? 'unknown')
            .replaceAll(RegExp(r'[.#$\[\]]'), '_');
        deviceId = '${cleanIdentifier}_${DateTime.now().millisecondsSinceEpoch}';
      } else {
        deviceId = 'device_${DateTime.now().millisecondsSinceEpoch}';
      }
      
      // Double check: pastikan tidak ada karakter terlarang
      deviceId = deviceId.replaceAll(RegExp(r'[.#$\[\]]'), '_');
      
      // Simpan device ID ke local storage
      await prefs.setString(deviceIdKey, deviceId);
      print('Created New Clean Device ID: $deviceId'); // Debug print
    }
    
    return deviceId;
  }

  // Fungsi untuk membersihkan device ID yang sudah ada (jika perlu)
  Future<void> cleanExistingDeviceId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      const String deviceIdKey = 'device_id';
      
      String? existingId = prefs.getString(deviceIdKey);
      
      if (existingId != null && existingId.contains(RegExp(r'[.#$\[\]]'))) {
        print('Cleaning existing device ID: $existingId');
        
        // Bersihkan ID yang ada
        String cleanId = existingId.replaceAll(RegExp(r'[.#$\[\]]'), '_');
        
        // Simpan ID yang sudah dibersihkan
        await prefs.setString(deviceIdKey, cleanId);
        
        print('Cleaned device ID: $cleanId');
      }
    } catch (e) {
      print('Error cleaning device ID: $e');
    }
  }

  // Fungsi untuk reset device ID (untuk testing)
  Future<void> resetDeviceId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('device_id');
      print('Device ID reset - will generate new one');
    } catch (e) {
      print('Error resetting device ID: $e');
    }
  }

  // Debug: Cek device ID yang dihasilkan
  Future<void> debugDeviceId() async {
    try {
      print('=== DEVICE ID DEBUG ===');
      
      // Reset dulu untuk test
      await resetDeviceId();
      
      // Generate baru
      final newId = await _getOrCreateDeviceId();
      print('Generated Device ID: $newId');
      
      // Cek apakah mengandung karakter terlarang
      bool hasInvalidChars = newId.contains(RegExp(r'[.#$\[\]]'));
      print('Contains invalid chars: $hasInvalidChars');
      
      if (hasInvalidChars) {
        print('❌ Device ID contains invalid characters!');
        final cleanId = newId.replaceAll(RegExp(r'[.#$\[\]]'), '_');
        print('Clean version: $cleanId');
      } else {
        print('✅ Device ID is Firebase-safe');
      }
      
      // Test Firebase path
      try {
        final testRef = _maintenanceRef.child('schedules').child(newId);
        await testRef.set({'test': 'value'});
        print('✅ Firebase path test SUCCESS');
        
        // Cleanup test
        await testRef.remove();
        
      } catch (e) {
        print('❌ Firebase path test FAILED: $e');
      }
      
      print('=== DEVICE ID DEBUG COMPLETE ===');
      
    } catch (e) {
      print('❌ Debug device ID error: $e');
    }
  }
  
  // Start monitoring sensor data
  void _startMonitoring() {
    isMonitoring.value = true;
    
    _sensorRef.onValue.listen((event) {
      if (event.snapshot.exists) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        
        final double jarak = (data['jarak'] ?? 0).toDouble();
        final bool logic = data['logic'] ?? false;
        final String status = data['status'] ?? 'AMAN';
        
        // Update observable values
        currentDistance.value = jarak;
        currentLogic.value = logic;
        currentStatus.value = status;
        
        // Check if alert should be triggered
        if (status != lastStatus) {
          _triggerFloodAlert(status, jarak);
          lastStatus = status; // Update hanya jika status berubah
       }
      }
    });
  }
  
  // Trigger flood alert based on status
  void _triggerFloodAlert(String status, double distance) {
    String message;
    String action;
    
    switch (status.toUpperCase().trim()) {
      case 'PERINGATAN':
        message = 'Ketinggian air mulai naik. Waspada terhadap kondisi sekitar.';
        action = 'Pantau terus perkembangan kondisi air';
        break;
      case 'SIAGA 1':
        message = 'Air semakin tinggi! Siapkan diri untuk kemungkinan evakuasi.';
        action = 'Siapkan barang berharga dan dokumen penting';
        break;
      case 'BAHAYA':
        message = 'BAHAYA! Air sangat tinggi! Segera evakuasi ke tempat aman!';
        action = 'EVAKUASI SEGERA ke tempat yang lebih tinggi!';
        break;
      default: //AMAN
        message = 'Kondisi air normal. Tetap waspada.';
        action = 'Pantau kondisi sekitar';
    }
    
    NotificationService.showFloodAlert(
      status: status,
      distance: distance,
      message: message,
      action: action,
    );
  }
  
  // Check maintenance schedule
  // Future<void> _checkMaintenanceSchedule() async {
  //   try {
  //     final snapshot = await _maintenanceRef.get();
  //     if (snapshot.exists) {
  //       final data = Map<String, dynamic>.from(snapshot.value as Map);
  //       final int expired = data['expired'] ?? 0;
  //       final int timebase = data['timebase'] ?? 86400; // Default 24 hours
        
  //       final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        
  //       if (now >= expired) {
  //         // Trigger maintenance notification
  //         NotificationService.showMaintenanceAlert();
          
  //         // Update next maintenance time
  //         final nextMaintenance = now + timebase;
  //         await _maintenanceRef.update({'expired': nextMaintenance});
  //       }
  //     }
  //   } catch (e) {
  //     print('Error checking maintenance: $e');
  //   }
  // }

  // Initialize maintenance system - DIPERBAIKI
  Future<void> _initializeMaintenanceSystem() async {
    try {
      print('Initializing maintenance system...');
      
      // Pastikan struktur global ada terlebih dahulu
      await _ensureGlobalMaintenanceStructure();
      
      // Setup device schedule
      await _setupDeviceSchedule();
      
      // Start periodic checking (setiap 1 menit)
      _startMaintenanceTimer();
      
      // Check immediate (untuk testing)
      await _checkMaintenanceSchedule();
      
    } catch (e) {
      print('Error initializing maintenance system: $e');
    }
  }
  
  // Pastikan struktur global maintenance ada
  Future<void> _ensureGlobalMaintenanceStructure() async {
    try {
      final globalRef = _maintenanceRef.child('global');
      final snapshot = await globalRef.get();
      
      if (!snapshot.exists) {
        // Buat struktur global jika belum ada
        await globalRef.set({
          'timebase': 86400, // 1 hari dalam detik
        });
        print('Created global maintenance structure');
      }
    } catch (e) {
      print('Error ensuring global structure: $e');
    }
  }
  
  // Setup device schedule untuk device ini
  Future<void> _setupDeviceSchedule() async {
    try {
      final deviceId = await _getOrCreateDeviceId();
      final deviceScheduleRef = _maintenanceRef
          .child('schedules')
          .child(deviceId);
      
      final scheduleSnapshot = await deviceScheduleRef.get();
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      
      if (!scheduleSnapshot.exists) {
        // First time setup - set ke waktu kemarin agar langsung trigger
        final yesterday = now - 86400; // 1 hari yang lalu
        
        await deviceScheduleRef.set({
          'next_maintenance': yesterday,  // Akan trigger di check pertama
          'last_maintenance': 0,
          'device_info': {
            'created_at': now,
            'last_active': now,
            'platform': Platform.isAndroid ? 'Android' : 'iOS',
          }
        });
        
        print('Created device schedule for $deviceId with next_maintenance: $yesterday');
      } else {
        // Update last_active untuk device yang sudah ada
        await deviceScheduleRef
            .child('device_info/last_active')
            .set(now);
        print('Updated last_active for existing device $deviceId');
      }
    } catch (e) {
      print('Error setting up device schedule: $e');
    }
  }
  
  // Start maintenance timer - CEK BERKALA
  void _startMaintenanceTimer() {
    // Cancel timer yang ada jika ada
    _maintenanceTimer?.cancel();
    
    // Cek setiap 1 menit
    _maintenanceTimer = Timer.periodic(Duration(minutes: 1), (timer) {
      _checkMaintenanceSchedule();
    });
    
    print('Maintenance timer started - checking every 1 minute');
  }
  
  // Check maintenance schedule - DIPERBAIKI
  Future<void> _checkMaintenanceSchedule() async {
    try {
      final deviceId = await _getOrCreateDeviceId();
      
      // Get global timebase
      final timebaseSnapshot = await _maintenanceRef
          .child('global/timebase')
          .get();
      final int timebase = (timebaseSnapshot.value as int?) ?? 86400;
      
      // Get device schedule
      final deviceScheduleRef = _maintenanceRef
          .child('schedules')
          .child(deviceId);
      
      final scheduleSnapshot = await deviceScheduleRef.get();
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      
      if (!scheduleSnapshot.exists) {
        print('Device schedule not found, creating...');
        await _setupDeviceSchedule();
        return;
      }
      
      // Parse schedule data dengan null safety
      final scheduleValue = scheduleSnapshot.value;
      if (scheduleValue == null) {
        print('Schedule value is null, recreating...');
        await _setupDeviceSchedule();
        return;
      }
      
      final scheduleData = Map<String, dynamic>.from(scheduleValue as Map);
      final int nextMaintenance = scheduleData['next_maintenance'] ?? now;
      final int lastMaintenance = scheduleData['last_maintenance'] ?? 0;
      
      // Update last active time
      await deviceScheduleRef
          .child('device_info/last_active')
          .set(now);
      
      print('Maintenance check - Current: $now, Next: $nextMaintenance');
      print('Maintenance check - Current: $now, Next: $lastMaintenance');
      
      // Check jika sudah waktunya maintenance
      if (now >= nextMaintenance) {
        print('Triggering maintenance notification for device $deviceId');
        
        // Trigger maintenance notification
        await NotificationService.showMaintenanceAlert();
        
        // Update schedule untuk maintenance berikutnya
        final newNextMaintenance = now + timebase;
        await deviceScheduleRef.update({
          'last_maintenance': now,
          'next_maintenance': newNextMaintenance
        });
        
        print('Updated maintenance schedule - Next: $newNextMaintenance');
      }
    } catch (e) {
      print('Error checking maintenance: $e');
    }
  }
  
  // Manual trigger maintenance (untuk testing)
  Future<void> triggerTestMaintenance() async {
    try {
      print('Manual maintenance trigger');
      await NotificationService.showMaintenanceAlert();
      
      // Update schedule juga
      final deviceId = await _getOrCreateDeviceId();
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final timebaseSnapshot = await _maintenanceRef
          .child('global/timebase')
          .get();
      final int timebase = (timebaseSnapshot.value as int?) ?? 86400;
      
      final deviceScheduleRef = _maintenanceRef
          .child('schedules')
          .child(deviceId);
      
      await deviceScheduleRef.update({
        'last_maintenance': now,
        'next_maintenance': now + timebase
      });
      
    } catch (e) {
      print('Error in manual maintenance trigger: $e');
    }
  }
  
  // Get maintenance info untuk debugging
  Future<Map<String, dynamic>?> getMaintenanceInfo() async {
    try {
      final deviceId = await _getOrCreateDeviceId();
      final deviceScheduleRef = _maintenanceRef
          .child('schedules')
          .child(deviceId);
      
      final snapshot = await deviceScheduleRef.get();
      if (snapshot.exists && snapshot.value != null) {
        return Map<String, dynamic>.from(snapshot.value as Map);
      }
      return null;
    } catch (e) {
      print('Error getting maintenance info: $e');
      return null;
    }
  }

  // Debug function - panggil ini dari UI untuk test
  Future<void> debugMaintenanceSystem() async {
    print('=== DEBUGGING MAINTENANCE SYSTEM ===');
    
    try {
      // 1. Test Firebase connection
      print('1. Testing Firebase connection...');
      final testRef = _database.child('test_connection');
      await testRef.set({'timestamp': DateTime.now().millisecondsSinceEpoch});
      print('✅ Firebase write test SUCCESS');
      
      // 2. Check device ID
      print('2. Getting device ID...');
      final deviceId = await _getOrCreateDeviceId();
      print('✅ Device ID: $deviceId');
      
      // 3. Check if maintenance path exists
      print('3. Checking maintenance path...');
      final maintenanceSnapshot = await _maintenanceRef.get();
      print('Maintenance exists: ${maintenanceSnapshot.exists}');
      if (maintenanceSnapshot.exists) {
        print('Maintenance data: ${maintenanceSnapshot.value}');
      }
      
      // 4. Check global timebase
      print('4. Checking global timebase...');
      final globalRef = _maintenanceRef.child('global');
      final globalSnapshot = await globalRef.get();
      print('Global exists: ${globalSnapshot.exists}');
      if (globalSnapshot.exists) {
        print('Global data: ${globalSnapshot.value}');
      } else {
        print('Creating global structure...');
        await globalRef.set({'timebase': 86400});
        print('✅ Global structure created');
      }
      
      // 5. Check schedules
      print('5. Checking schedules...');
      final schedulesRef = _maintenanceRef.child('schedules');
      final schedulesSnapshot = await schedulesRef.get();
      print('Schedules exists: ${schedulesSnapshot.exists}');
      if (schedulesSnapshot.exists) {
        print('Schedules data: ${schedulesSnapshot.value}');
      }
      
      // 6. Try to create device schedule
      print('6. Creating device schedule...');
      final deviceScheduleRef = schedulesRef.child(deviceId);
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      
      final scheduleData = {
        'next_maintenance': now - 3600, // 1 jam yang lalu untuk test
        'last_maintenance': 0,
        'device_info': {
          'created_at': now,
          'last_active': now,
          'platform': Platform.isAndroid ? 'Android' : 'iOS',
        }
      };
      
      await deviceScheduleRef.set(scheduleData);
      print('✅ Device schedule created');
      
      // 7. Verify device schedule
      print('7. Verifying device schedule...');
      final verifySnapshot = await deviceScheduleRef.get();
      print('Device schedule exists: ${verifySnapshot.exists}');
      if (verifySnapshot.exists) {
        print('Device schedule data: ${verifySnapshot.value}');
      }
      
      // 8. Test notification
      print('8. Testing notification...');
      await NotificationService.showMaintenanceAlert();
      print('✅ Notification sent');
      
      print('=== DEBUG COMPLETE ===');
      
    } catch (e, stackTrace) {
      print('❌ DEBUG ERROR: $e');
      print('Stack trace: $stackTrace');
    }
  }

  // Fungsi untuk manual setup struktur Firebase
  Future<void> manualSetupFirebaseStructure() async {
    try {
      print('Setting up Firebase structure manually...');
      
      // 1. Setup global
      await _maintenanceRef.child('global').set({
        'timebase': 86400
      });
      print('✅ Global setup complete');
      
      // 2. Setup schedules node (empty first)
      await _maintenanceRef.child('schedules').set({
        'placeholder': 'temp'
      });
      print('✅ Schedules node created');
      
      // 3. Remove placeholder
      await _maintenanceRef.child('schedules/placeholder').remove();
      print('✅ Placeholder removed');
      
      // 4. Create device schedule
      final deviceId = await _getOrCreateDeviceId();
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      
      await _maintenanceRef.child('schedules').child(deviceId).set({
        'next_maintenance': now - 3600, // 1 jam lalu
        'last_maintenance': 0,
        'device_info': {
          'created_at': now,
          'last_active': now,
          'platform': Platform.isAndroid ? 'Android' : 'iOS',
        }
      });
      
      print('✅ Manual setup complete for device: $deviceId');
      
    } catch (e) {
      print('❌ Manual setup error: $e');
    }
  }

  // Fungsi untuk cek permission device
  Future<void> checkDevicePermissions() async {
    print('=== CHECKING DEVICE PERMISSIONS ===');
    
    try {
      // 1. Notification permission
      final notifPermission = await Permission.notification.status;
      print('Notification permission: $notifPermission');
      
      if (notifPermission.isDenied) {
        final result = await Permission.notification.request();
        print('Notification permission request result: $result');
      }
      
      // 2. Device info access
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        print('Android ID: ${androidInfo.id}');
        print('Device: ${androidInfo.device}');
        print('Model: ${androidInfo.model}');
      }
      
      // 3. SharedPreferences access
      final prefs = await SharedPreferences.getInstance();
      final testKey = 'test_${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString(testKey, 'test_value');
      final testValue = prefs.getString(testKey);
      print('SharedPreferences test: $testValue');
      
      print('=== PERMISSION CHECK COMPLETE ===');
      
    } catch (e) {
      print('❌ Permission check error: $e');
    }
  }

  // Fungsi untuk monitoring real-time Firebase
  void startFirebaseMonitoring() {
    print('Starting Firebase monitoring...');
    
    // Monitor maintenance path
    _maintenanceRef.onValue.listen((event) {
      print('🔥 Maintenance data changed: ${event.snapshot.value}');
    });
    
    // Monitor schedules specifically
    _maintenanceRef.child('schedules').onValue.listen((event) {
      print('📅 Schedules data changed: ${event.snapshot.value}');
    });
  }
  
  void stopMonitoring() {
    isMonitoring.value = false;
  }
}