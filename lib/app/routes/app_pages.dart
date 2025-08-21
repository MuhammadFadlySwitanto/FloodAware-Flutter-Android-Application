import 'package:flood_aware/app/modules/maintenance_todo/maintenance_todo_page.dart';
import 'package:flood_aware/main.dart';
import 'package:get/get.dart';

import '../modules/home/bindings/home_binding.dart';
import '../modules/home/views/home_view.dart';
import '../modules/history/views/history_view.dart';
import '../modules/history/bindings/history_binding.dart';
import '../modules/customer_service/views/customer_service_view.dart';
import '../modules/customer_service/bindings/customer_service_binding.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const INITIAL = Routes.SPLASH; // Splash sebagai halaman pertama

  static final routes = [
    GetPage(
      name: Routes.SPLASH,
      page: () => const SplashScreen(),
    ),
    GetPage(
      name: Routes.HOME,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: Routes.HISTORY,
      page: () => const HistoryView(),
      binding: HistoryBinding(),
    ),
    GetPage(
      name: Routes.customerService,
      page: () => const CustomerServiceView(),
      binding: CustomerServiceBinding(),
    ),
    GetPage(
      name: '/maintenance-todo',
      page: () =>const MaintenanceTodoPage(),
      binding: BindingsBuilder(() {
        Get.lazyPut<MaintenanceTodoController>(() => MaintenanceTodoController());
      }),
    ),
    // GetPage(
    //   name: Routes.HISTORY,
    //   page: () => const SettingsView(),
    //   binding: SettingsBinding(),
    // ),
  ];
}
