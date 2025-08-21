import 'package:get/get.dart';

import '../controllers/home_controller.dart';
import '../../../data/providers/firebase_provider.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(
      () => HomeController(),
    );
    Get.lazyPut<FirebaseProvider>(() => FirebaseProvider());

  }
}
