import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'app/routes/app_pages.dart';
import 'package:firebase_core/firebase_core.dart';
// import 'package:firebase_database/firebase_database.dart'; // ← Tambahkan ini
import 'firebase_options.dart';
import 'app/core/services/connectivity_service.dart';
import 'app/core/services/notification_service.dart';
import 'app/core/services/flood_monitoring_service.dart';
// import 'app/data/providers/firebase_provider.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize FirebaseProvider first
  // await Get.put(FirebaseProvider());  // Tambahkan ini
  // FirebaseDatabase.instance.setLoggingEnabled(true);

  // Inisialisasi konektivitas service
  await NotificationService.init();
  await Get.putAsync(() => ConnectivityService().init());
  Get.put(FloodMonitoringService());
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    print("Main: Building GetMaterialApp with initialRoute ${Routes.SPLASH}");
    return GetMaterialApp(
      title: "FloodAware",
      initialRoute: Routes.SPLASH,
      getPages: AppPages.routes,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  bool _isConnected = true;
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    print("SplashScreen: initState called");
    
    // Animasi untuk logo
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    
    _animationController.forward();
    
    // Periksa koneksi internet
    _checkConnectivity();
  }

  Future<void> _checkConnectivity() async {
    var connectivityResult = await Connectivity().checkConnectivity();
    setState(() {
      _isConnected = connectivityResult != ConnectivityResult.none;
    });

    if (_isConnected) {
      // Jika terhubung, lanjutkan ke Home setelah 3 detik
      Future.delayed(const Duration(seconds: 3), () {
        print("SplashScreen: Navigating to HomePage");
        Get.offNamed(Routes.HOME);
      });
    }
    // Jika tidak terhubung, tetap di layar splash dengan status no connection
  }

  Future<void> _retryConnection() async {
    setState(() {
      _animationController.reset();
      _animationController.forward();
    });
    
    await _checkConnectivity();
  }

  Widget _buildLogo() {
    return FadeTransition(
      opacity: _animation,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 120,
            height: 160,
            decoration: BoxDecoration(
              color: Colors.blue.shade700,
              borderRadius: BorderRadius.circular(80),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.shade900.withOpacity(0.6),
                  blurRadius: 12,
                  spreadRadius: 2,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 20,
            child: Container(
              width: 100,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(40),
              ),
              child: ClipPath(
                clipper: WaveClipper(),
                child: Container(color: Colors.blue.shade300),
              ),
            ),
          ),
          Container(
            width: 60,
            height: 90,
            decoration: BoxDecoration(
              color: Colors.blue.shade300,
              borderRadius: BorderRadius.circular(50),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoConnectionView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLogo(),
        const SizedBox(height: 32),
        Text(
          'FloodAware',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade900,
              ),
        ),
        const SizedBox(height: 12),
        Text(
          'Early Flood Warning & Monitoring',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.blue.shade700,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 40),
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
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            'FloodAware membutuhkan koneksi internet untuk memantau data banjir secara real-time',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade600,
                ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: _retryConnection,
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
    );
  }

  Widget _buildLoadingView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLogo(),
        const SizedBox(height: 32),
        Text(
          'FloodAware',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade900,
              ),
        ),
        const SizedBox(height: 12),
        Text(
          'Early Flood Warning & Monitoring',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.blue.shade700,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 40),
        CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade700),
        ),
        const SizedBox(height: 16),
        Text(
          'Memuat Data...',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.blue.shade700,
              ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    print("SplashScreen: build() called");
    return Scaffold(
      backgroundColor: Colors.blue.shade50,
      body: Center(
        child: _isConnected ? _buildLoadingView() : _buildNoConnectionView(),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
}

class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.7);
    
    var firstControlPoint = Offset(size.width * 0.25, size.height);
    var firstEndPoint = Offset(size.width * 0.5, size.height * 0.8);
    path.quadraticBezierTo(
      firstControlPoint.dx, 
      firstControlPoint.dy, 
      firstEndPoint.dx, 
      firstEndPoint.dy
    );
    
    var secondControlPoint = Offset(size.width * 0.75, size.height * 0.6);
    var secondEndPoint = Offset(size.width, size.height * 0.8);
    path.quadraticBezierTo(
      secondControlPoint.dx, 
      secondControlPoint.dy, 
      secondEndPoint.dx, 
      secondEndPoint.dy
    );
    
    path.lineTo(size.width, 0);
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}