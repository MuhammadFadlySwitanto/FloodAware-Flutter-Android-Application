import 'package:get/get.dart';
import '../../../data/models/water_level_model.dart';
import '../../../data/providers/firebase_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class HistoryController extends GetxController {
  final FirebaseProvider _firebaseProvider = Get.find<FirebaseProvider>();
  
  // Data observable
  final RxList<WaterLevelModel> historicalData = <WaterLevelModel>[].obs;

  // Add this to access alert config
  final Rx<AlertConfigModel?> alertConfig = Rx<AlertConfigModel?>(null);
  
  // UI state observables
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  
  // Filter variables
  final Rx<DateTime?> startDate = Rx<DateTime?>(null);
  final Rx<DateTime?> endDate = Rx<DateTime?>(null);
  final RxBool isDescending = true.obs;
  final RxInt pageSize = 20.obs;
  final RxInt currentPage = 1.obs;
  final RxInt totalItems = 0.obs;
  final RxInt totalPages = 1.obs;

  // Constants for max rows
  static const int maxRows = 60;

  
  @override
  void onInit() async {
    super.onInit();
    // Fetch alert config first
    try {
      alertConfig.value = await _firebaseProvider.getAlertConfig();
    } catch (e) {
      print('Error fetching alert config: $e');
    }
    fetchHistoricalData();
  }
  
  Future<void> fetchHistoricalData() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      
      final data = await _firebaseProvider.getHistoricalData(
        startDate: startDate.value,
        endDate: endDate.value,
        descending: isDescending.value,
        limit: maxRows,
      );
      
      historicalData.value = data;
      totalItems.value = data.length;

      // Update totalPages secara reaktif
      totalPages.value = (totalItems.value / pageSize.value).ceil().clamp(1, 999);
      
    } catch (e) {
      errorMessage.value = 'Error: ${e.toString()}';
    } finally {
      isLoading.value = false;
    }
  }
  
  void setStartDate(DateTime? date) {
    startDate.value = date;
    currentPage.value = 1; // Reset to first page
    fetchHistoricalData();
  }
  
  void setEndDate(DateTime? date) {
    endDate.value = date;
    currentPage.value = 1; // Reset to first page
    fetchHistoricalData();
  }
  
  void toggleSortOrder() {
    isDescending.value = !isDescending.value;
    fetchHistoricalData();
  }
  
  void nextPage() {
    if (currentPage.value < totalPages.value) {
      currentPage.value++;
    }
  }
  
  void previousPage() {
    if (currentPage.value > 1) {
      currentPage.value--;
    }
  }
  
  
  List<WaterLevelModel> get paginatedData {
    final startIndex = (currentPage.value - 1) * pageSize.value;
    final endIndex = startIndex + pageSize.value;
    
    if (startIndex >= historicalData.length) {
      return [];
    }
    
    final safeEnd = endIndex.clamp(0, historicalData.length);
    if (startIndex >= safeEnd) return [];

    return historicalData.sublist(startIndex, safeEnd);

  }
  
  // UPDATED: Method baru untuk format datetime dari field datetime
  String formatDateTime(DateTime? datetime) {
    if (datetime == null) return "-";
    print('DATETIME: $datetime');
    return DateFormat('dd/MM/yyyy - HH:mm:ss').format(datetime);
  }

    // UPDATED: Method fallback jika datetime null, gunakan timestamp field
  String getDisplayDateTime(WaterLevelModel data) {
    if (data.datetime != null) {
      return formatDateTime(data.datetime);
    } else if (data.timestamp.isNotEmpty) {
      // Fallback ke timestamp field jika datetime tidak ada
      return data.timestamp;
    } else {
      return "-";
    }
  }

   // Add this new method to determine status
  String determineStatus(double jarak) {
    if (alertConfig.value == null) return 'unknown';
    
    final config = alertConfig.value!;
    
    // Lower jarak means water is closer to sensor (more dangerous)
    if (jarak <= config.bahaya) {
      return 'bahaya';
    } else if (jarak <= config.siaga1) {
      return 'siaga1';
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
        return Colors.yellow.shade700;
      case 'siaga1':
        return Colors.orange;
      case 'bahaya':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }
  
  // Reset all filters
  void resetFilters() {
    startDate.value = null;
    endDate.value = null;
    isDescending.value = true;
    currentPage.value = 1;
    fetchHistoricalData();
  }
}