import 'package:get/get.dart';
import '../../../data/models/water_level_model.dart';
import '../../../data/providers/firebase_provider.dart';
import 'package:flutter/material.dart';

class HomeController extends GetxController {
  final FirebaseProvider _firebaseProvider = Get.find<FirebaseProvider>();
  
  // Data observables
  final Rx<WaterLevelModel?> currentWaterLevel = Rx<WaterLevelModel?>(null);
  final Rx<AlertConfigModel?> alertConfig = Rx<AlertConfigModel?>(null);
  final RxList<WaterLevelModel> recentData = <WaterLevelModel>[].obs;
  final RxList<WaterLevelModel> chartData = <WaterLevelModel>[].obs;
  
  // UI state observables
  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;
  
  @override
  void onInit() {
    super.onInit();
    fetchInitialData();
    listenToWaterLevelChanges();
  }
  
  Future<void> fetchInitialData() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      
      // Fetch alert config
      alertConfig.value = await _firebaseProvider.getAlertConfig();
      
      // Fetch current water level
      currentWaterLevel.value = await _firebaseProvider.getCurrentWaterLevel();
      
      // Fetch recent historical data (last 5 entries)
      recentData.value = await _firebaseProvider.getHistoricalData(limit: 5);

      // Fetch chart data (last 24 entries for example)
      chartData.value = await _firebaseProvider.getHistoricalData(limit: 24);
      chartData.sort((a, b) {
        if (a.datetime == null && b.datetime == null) return 0;
        if (a.datetime == null) return 1;
        if (b.datetime == null) return -1;
        return a.datetime!.compareTo(b.datetime!);
      });
      
    } catch (e) {
      errorMessage.value = 'Error: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }
  
  void listenToWaterLevelChanges() {
    _firebaseProvider.listenToWaterLevelChanges().listen(
      (waterLevel) {
        currentWaterLevel.value = waterLevel;
        // Refresh recent data when new data arrives
        fetchRecentData();
      },
      onError: (error) {
        errorMessage.value = 'Stream error: ${error.toString()}';
      }
    );
  }
  
  Future<void> fetchRecentData() async {
    try {
      recentData.value = await _firebaseProvider.getHistoricalData(limit: 5);
    } catch (e) {
      print('Error fetching recent data: $e');
    }
  }

  String determineStatus(double jarak) {
    if (alertConfig.value == null) return 'unknown';
    
    final config = alertConfig.value!;
    
    // Remember: Lower jarak means water is closer to sensor (more dangerous)
    if (jarak <= config.bahaya) {
      return 'bahaya';
    } else if (jarak <= config.siaga1) {
      return 'siaga 1';
    } else if (jarak <= config.peringatan) {
      return 'peringatan';
    } else {
      return 'aman';
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'aman':
        return Colors.green;
      case 'peringatan':
        return Colors.yellow;
      case 'siaga 1':
        return Colors.orange;
      case 'bahaya':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }
  
  String getStatusDescription(String status) {
    switch (status.toLowerCase()) {
      case 'aman':
        return 'Ketinggian air normal, tidak ada bahaya banjir.';
      case 'peringatan':
        return 'Ketinggian air mulai naik, perhatikan perkembangan.';
      case 'siaga 1':
        return 'Potensi banjir tinggi, siapkan evakuasi jika diperlukan.';
      case 'bahaya':
        return 'Bahaya banjir! Segera evakuasi ke tempat yang lebih tinggi.';
      default:
        return 'Status tidak diketahui.';
    }
  }
  
  // Convert water level to percentage for visualization
  double getWaterLevelPercentage() {
    if (currentWaterLevel.value == null || alertConfig.value == null) return 0.0;
    
    double jarak = currentWaterLevel.value!.jarak;
    double maxLevel = alertConfig.value!.aman;
    
    // Invert the percentage since jarak is distance from sensor (higher number = less water)
    double percentage = (maxLevel - jarak) / maxLevel;
    return percentage.clamp(0.0, 1.0);
  }

  // Tambahkan methods ini ke dalam class HomeController

  // Helper methods untuk inversi nilai dan ketinggian air
  double invertWaterLevel(double jarak) {
    // Asumsi: sensor berada di ketinggian maksimum dari dasar
    // Sesuaikan maxSensorHeight dengan setup sensor Anda
    const double maxSensorHeight = 100.0; 
    return maxSensorHeight - jarak;
  }

  double getWaterHeight(double jarak) {
    // Menghitung ketinggian air sebenarnya
    const double maxSensorHeight = 100.0;
    return maxSensorHeight - jarak;
  }

  double getMinInvertedY() {
    if (chartData.isEmpty) return 0;
    
    final invertedValues = chartData
        .map((e) => invertWaterLevel(e.jarak))
        .toList();
    
    final minValue = invertedValues.reduce((a, b) => a < b ? a : b);
    
    // Beri padding 10% ke bawah, minimum 0
    return (minValue * 0.9).floorToDouble().clamp(0, double.infinity);
  }

  double getMaxInvertedY() {
    if (chartData.isEmpty) return 100;
    
    final invertedValues = chartData
        .map((e) => invertWaterLevel(e.jarak))
        .toList();
    
    final maxValue = invertedValues.reduce((a, b) => a > b ? a : b);
    
    // Beri padding 10% ke atas
    return (maxValue * 1.1).ceilToDouble();
  }

  // UPDATED: Helper untuk mendapatkan DateTime dengan fallback
  DateTime? getDateTime(WaterLevelModel data) {
    return data.datetime;
  }

  // UPDATED: Helper untuk format display datetime
  String getDisplayDateTime(WaterLevelModel data) {
    if (data.datetime != null) {
      return data.datetime.toString();
    } else if (data.timestamp.isNotEmpty) {
      return data.timestamp;
    } else {
      return "-";
    }
  }
  
  // Refresh all data
  void refreshData() {
    fetchInitialData();
  }
}