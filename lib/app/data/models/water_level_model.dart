class WaterLevelModel {
  final double jarak;
  // final bool logic;
  final String status;
  final String timestamp;
  // final int? rawTimestamp;
  DateTime? datetime;

  WaterLevelModel({
    required this.jarak,
    // required this.logic,
    required this.status,
    required this.timestamp,
    // this.rawTimestamp,
    this.datetime,
  });

  factory WaterLevelModel.fromJson(Map<String, dynamic> json, [String? id]) {
    return WaterLevelModel(
      jarak: json['jarak'] is int 
          ? (json['jarak'] as int).toDouble() 
          : json['jarak'] is double 
              ? json['jarak'] 
              : 0.0,
      // logic: json['logic'] ?? false,
      status: json['status'] ?? 'aman',
      timestamp: json['timestamp'] ?? '',
      // rawTimestamp: id != null ? int.tryParse(id) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'jarak': jarak,
      // 'logic': logic,
      'status': status,
      'timestamp': timestamp,
    };
  }
}

class AlertConfigModel {
  final double aman;
  final double bahaya;
  final double peringatan;
  final double siaga1;

  AlertConfigModel({
    required this.aman,
    required this.bahaya,
    required this.peringatan, 
    required this.siaga1,
  });

  factory AlertConfigModel.fromJson(Map<String, dynamic> json) {
    return AlertConfigModel(
      aman: json['aman'] is int 
          ? (json['aman'] as int).toDouble() 
          : json['aman'] ?? 100.0,
      bahaya: json['bahaya'] is int 
          ? (json['bahaya'] as int).toDouble() 
          : json['bahaya'] ?? 30.0,
      peringatan: json['peringatan'] is int 
          ? (json['peringatan'] as int).toDouble() 
          : json['peringatan'] ?? 70.0,
      siaga1: json['siaga1'] is int 
          ? (json['siaga1'] as int).toDouble() 
          : json['siaga1'] ?? 50.0,
    );
  }
}