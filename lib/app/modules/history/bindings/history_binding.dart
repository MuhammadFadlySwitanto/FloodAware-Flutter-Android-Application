import 'package:get/get.dart';
import '../controllers/history_controller.dart';
import '../../../data/providers/firebase_provider.dart';

class HistoryBinding extends Bindings {
  @override
  void dependencies() {
    print('HistoryBinding dependencies initialized');
    // Ensure FirebaseProvider is registered if not already
    if (!Get.isRegistered<FirebaseProvider>()) {
      Get.lazyPut<FirebaseProvider>(() => FirebaseProvider());
    }
    
    Get.lazyPut<HistoryController>(() => HistoryController());
  }
}