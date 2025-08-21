import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';
import '../models/water_level_model.dart';

class FirebaseProvider extends GetxService {
  final FirebaseDatabase _database = FirebaseDatabase.instance;

  // Mendapatkan data konfigurasi alert
  Future<AlertConfigModel> getAlertConfig() async {
    try {
      DatabaseReference ref = _database.ref('alert_config');
      DatabaseEvent event = await ref.once();
      
      if (event.snapshot.value != null) {
        Map<String, dynamic> data = Map<String, dynamic>.from(
            event.snapshot.value as Map);
        return AlertConfigModel.fromJson(data);
      }
      
      // Default values if no config is found
      return AlertConfigModel(
        aman: 100.0,
        bahaya: 30.0,
        peringatan: 70.0,
        siaga1: 50.0,
      );
    } catch (e) {
      print('Error fetching alert config: $e');
      // Default values if error occurs
      return AlertConfigModel(
        aman: 100.0,
        bahaya: 30.0,
        peringatan: 70.0,
        siaga1: 50.0,
      );
    }
  }

  // Mendapatkan data sensor terkini
  Future<WaterLevelModel> getCurrentWaterLevel() async {
    try {
      DatabaseReference ref = _database.ref('sensor_data/sensor_data');
      DatabaseEvent event = await ref.once();
      
      if (event.snapshot.value != null) {
        Map<String, dynamic> data = Map<String, dynamic>.from(
            event.snapshot.value as Map);
        return WaterLevelModel.fromJson(data);
      }
      
      throw Exception('No current water level data found');
    } catch (e) {
      print('Error fetching current water level: $e');
      rethrow;
    }
  }

  // Stream untuk mendapatkan data sensor secara real-time
  Stream<WaterLevelModel> listenToWaterLevelChanges() {
    DatabaseReference ref = _database.ref('sensor_data/sensor_data');
    return ref.onValue.map((event) {
      if (event.snapshot.value != null) {
        Map<String, dynamic> data = 
            Map<String, dynamic>.from(event.snapshot.value as Map);
        return WaterLevelModel.fromJson(data);
      }
      throw Exception('No data available');
    });
  }

  // Mendapatkan data historis
  Future<List<WaterLevelModel>> getHistoricalData({
    DateTime? startDate,
    DateTime? endDate,
    bool descending = true,
    int limit = 50,
  }) async {
    try {
      DatabaseReference ref = _database.ref('sensor_data/historical_data');
      Query query = ref.limitToLast(limit);

    DatabaseEvent event = await query.once();
    List<WaterLevelModel> waterLevelList = [];

    if (event.snapshot.value != null) {
      Map<dynamic, dynamic> values =
          event.snapshot.value as Map<dynamic, dynamic>;

      for (var entry in values.entries) {
        if (entry.value is Map) {
          Map<String, dynamic> data =
              Map<String, dynamic>.from(entry.value as Map);

          // Parsing datetime
          final datetimeString = data['datetime'];
          if (datetimeString != null) {
            try {
              final datetime = DateTime.parse(datetimeString);
              final model = WaterLevelModel.fromJson(data);
              model.datetime = datetime;

              waterLevelList.add(model);
            } catch (e) {
              print('Invalid datetime format: $datetimeString');
            }
          }
        }
      }

      // Filter by date range
      if (startDate != null || endDate != null) {
        waterLevelList = waterLevelList.where((item) {
          final dt = item.datetime;
          if (dt == null) return false;

          if (startDate != null && dt.isBefore(startDate)) return false;
          if (endDate != null && dt.isAfter(endDate)) return false;

          return true;
        }).toList();
      }

      // Sort
      waterLevelList.sort((a, b) {
        if (descending) {
          return b.datetime!.compareTo(a.datetime!);
        } else {
          return a.datetime!.compareTo(b.datetime!);
        }
      });
    }
      
      return waterLevelList;
    } catch (e) {
      print('Error fetching historical data: $e');
      return [];
    }
  }
}