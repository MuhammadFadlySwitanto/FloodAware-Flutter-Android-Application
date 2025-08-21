// lib/app/modules/maintenance_todo/maintenance_todo_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MaintenanceTodoController extends GetxController {
  final RxList<Map<String, dynamic>> todoItems = <Map<String, dynamic>>[
    {
      'title': 'Periksa Sensor Ketinggian Air',
      'description': 'Pastikan sensor tidak tertutup lumpur atau debris',
      'completed': false.obs,
    },
    {
      'title': 'Bersihkan Area Sensor',
      'description': 'Bersihkan area sekitar sensor dari sampah dan tanaman',
      'completed': false.obs,
    },
    {
      'title': 'Kalibrasi Sensor',
      'description': 'Lakukan kalibrasi ulang untuk memastikan akurasi pembacaan',
      'completed': false.obs,
    },
    {
      'title': 'Periksa Koneksi Internet',
      'description': 'Pastikan koneksi internet stabil untuk pengiriman data',
      'completed': false.obs,
    },
    {
      'title': 'Tes Sistem Alarm',
      'description': 'Uji coba sistem peringatan dan notifikasi',
      'completed': false.obs,
    },
    {
      'title': 'Periksa Baterai/Power Supply',
      'description': 'Pastikan pasokan daya sistem dalam kondisi baik',
      'completed': false.obs,
    },
  ].obs;
  
  int get completedCount => todoItems.where((item) => (item['completed'] as RxBool).value).length;
  int get totalCount => todoItems.length;
  bool get allCompleted => completedCount == totalCount;
  
  void toggleCompletion(int index) {
    (todoItems[index]['completed'] as RxBool).toggle();
  }
  
  void submitMaintenance() {
    if (allCompleted) {
      Get.dialog(
        AlertDialog(
          title: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Maintenance Selesai!',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis, // opsional
                  softWrap: true,
                ),
              ),
            ],
          ),
          content: Text(
            'Terima kasih telah menyelesaikan semua checklist maintenance. '
            'Sistem FloodAware siap beroperasi optimal!',
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: Text('Tutup'),
            ),
            ElevatedButton(
              onPressed: () {
                Get.back(); // Close dialog
                Get.back(); // Return to previous page
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: Text('Selesai'),
            ),
          ],
        ),
      );
    } else {
      Get.snackbar(
        'Belum Lengkap',
        'Harap selesaikan semua checklist maintenance terlebih dahulu.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
    }
  }
}

class MaintenanceTodoPage extends GetView<MaintenanceTodoController> {
  const MaintenanceTodoPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue.shade50,
      appBar: AppBar(
        title: Text('Maintenance Checklist'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Progress Header
          Container(
            margin: EdgeInsets.all(16),
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.build_circle, color: Colors.blue.shade700, size: 32),
                    SizedBox(width: 12),
                    Text(
                      'Maintenance Rutin',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Obx(() => Column(
                  children: [
                    LinearProgressIndicator(
                      value: controller.totalCount > 0 ? controller.completedCount / controller.totalCount : 0,
                      backgroundColor: Colors.grey.shade300,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                      minHeight: 8,
                    ),
                    SizedBox(height: 8),
                    Text(
                      '${controller.completedCount}/${controller.totalCount} Selesai',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                )),
              ],
            ),
          ),
          
          // Checklist Items
          Expanded(
            child: Obx(() => ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 16),
              itemCount: controller.todoItems.length,
              itemBuilder: (context, index) {
                final item = controller.todoItems[index];
                return Container(
                  margin: EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Obx(() => CheckboxListTile(
                    value: (item['completed'] as RxBool).value,
                    onChanged: (_) => controller.toggleCompletion(index),
                    title: Text(
                      item['title'],
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: (item['completed'] as RxBool).value 
                            ? TextDecoration.lineThrough 
                            : TextDecoration.none,
                        color: (item['completed'] as RxBool).value 
                            ? Colors.grey.shade600 
                            : Colors.grey.shade800,
                      ),
                    ),
                    subtitle: Text(
                      item['description'],
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        decoration: (item['completed'] as RxBool).value 
                            ? TextDecoration.lineThrough 
                            : TextDecoration.none,
                      ),
                    ),
                    activeColor: Colors.green,
                    checkColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  )),
                );
              },
            )),
          ),
          
          // Submit Button
          Container(
            padding: EdgeInsets.all(16),
            child: Obx(() => SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: controller.submitMaintenance,
                style: ElevatedButton.styleFrom(
                  backgroundColor: controller.allCompleted ? Colors.green : Colors.blue.shade700,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(controller.allCompleted ? Icons.check_circle : Icons.assignment_turned_in),
                    SizedBox(width: 8),
                    Text(
                      controller.allCompleted ? 'Maintenance Selesai!' : 'Submit Maintenance',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )),
          ),
        ],
      ),
    );
  }
}