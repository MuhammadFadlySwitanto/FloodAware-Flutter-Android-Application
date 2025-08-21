import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
// import 'package:cloud_functions/cloud_functions.dart';
// Atau jika tidak pakai Firebase, gunakan http:
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

class CustomerServiceController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final messageController = TextEditingController();
  
  final RxBool isLoading = false.obs;
  final RxString selectedContactMethod = 'Email'.obs;
  
  final String developerEmail = 'muhammadfadlyswitanto@gmail.com';
  final String developerWhatsapp = '6282258611166';
  
  void setContactMethod(String method) {
    selectedContactMethod.value = method;
  }
  
  String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Nama tidak boleh kosong';
    }
    return null;
  }
  
  String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email tidak boleh kosong';
    }
    if (!GetUtils.isEmail(value)) {
      return 'Format email tidak valid';
    }
    return null;
  }
  
  String? validateMessage(String? value) {
    if (value == null || value.isEmpty) {
      return 'Pesan tidak boleh kosong';
    }
    if (value.length < 10) {
      return 'Pesan terlalu pendek (minimal 10 karakter)';
    }
    return null;
  }
  
  Future<void> submitForm() async {
    if (!formKey.currentState!.validate()) return;
    
    isLoading.value = true;
    
    try {
      if (selectedContactMethod.value == 'Email') {
        await _sendEmailViaFormspree();
      } else {
        await _launchWhatsapp();
      }
      
      // Dialog sukses hanya muncul jika email benar-benar terkirim
      Get.dialog(
        AlertDialog(
          title: const Text('Berhasil'),
          content: Text(selectedContactMethod.value == 'Email' 
            ? 'Pesan Anda telah berhasil dikirim via email. Tim kami akan segera menghubungi Anda.'
            : 'WhatsApp telah terbuka. Silakan kirim pesan Anda.'),
          actions: [
            TextButton(
              onPressed: () {
                Get.back(); // Tutup dialog
                Get.back(); // Kembali ke halaman sebelumnya
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
      
      // Reset form
      nameController.clear();
      emailController.clear();
      messageController.clear();
      
    } catch (error) {
      Get.snackbar(
        'Error', 
        'Gagal mengirim pesan: $error',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
  
  // OPSI 1: Menggunakan Firebase Cloud Functions (Recommended)
  // Future<void> _sendEmailViaCloudFunction() async {
  //   final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable('sendEmail');
    
  //   final result = await callable.call({
  //     'to': developerEmail,
  //     'subject': 'FloodAware Customer Support - ${nameController.text}',
  //     'fromName': nameController.text,
  //     'fromEmail': emailController.text,
  //     'message': messageController.text,
  //     'appName': 'FloodAware',
  //   });
    
  //   if (result.data['success'] != true) {
  //     throw Exception(result.data['error'] ?? 'Gagal mengirim email');
  //   }
  // }
  
  // OPSI 1B: Menggunakan Formspree (Gratis, mudah setup)
  Future<void> _sendEmailViaFormspree() async {
    final url = Uri.parse('https://formspree.io/f/xrbqwnbw'); // Daftar di formspree.io
    
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'name': nameController.text,
        'email': emailController.text,
        'message': messageController.text,
        'subject': 'FloodAware Customer Support - ${nameController.text}',
      }),
    );
    
    if (response.statusCode != 200) {
      throw Exception('Gagal mengirim email via Formspree');
    }
  }
  
  // OPSI 2: Menggunakan API backend sendiri
  /* 
  Future<void> _sendEmailViaCustomAPI() async {
    final url = Uri.parse('https://your-backend-api.com/send-email');
    
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer YOUR_API_KEY', // Jika perlu auth
      },
      body: json.encode({
        'to': developerEmail,
        'subject': 'FloodAware Customer Support - ${nameController.text}',
        'fromName': nameController.text,
        'fromEmail': emailController.text,
        'message': messageController.text,
        'html': '''
          <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
            <h2 style="color: #2196F3;">Pesan dari FloodAware App</h2>
            <div style="background: #f5f5f5; padding: 20px; border-radius: 8px;">
              <p><strong>Nama:</strong> ${nameController.text}</p>
              <p><strong>Email:</strong> ${emailController.text}</p>
              <p><strong>Pesan:</strong></p>
              <div style="background: white; padding: 15px; border-radius: 4px; margin-top: 10px;">
                ${messageController.text.replaceAll('\n', '<br>')}
              </div>
            </div>
            <p style="color: #666; font-size: 12px; margin-top: 20px;">
              Dikirim dari aplikasi FloodAware
            </p>
          </div>
        ''',
      }),
    );
    
    if (response.statusCode != 200) {
      throw Exception('Gagal mengirim email: ${response.statusCode}');
    }
    
    final responseData = json.decode(response.body);
    if (responseData['success'] != true) {
      throw Exception(responseData['message'] ?? 'Email gagal dikirim');
    }
  }
  */
  
  // OPSI 3: Fallback - buka mailto (akan buka app email default)
  // Future<void> _sendEmailViaMailto() async {
  //   final String subject = Uri.encodeComponent('FloodAware Customer Support - ${nameController.text}');
  //   final String body = Uri.encodeComponent(
  //     'Nama: ${nameController.text}\n'
  //     'Email: ${emailController.text}\n\n'
  //     'Pesan:\n${messageController.text}\n\n'
  //     '---\nDikirim dari aplikasi FloodAware'
  //   );
    
  //   final String mailtoUrl = 'mailto:$developerEmail?subject=$subject&body=$body';
  //   final Uri uri = Uri.parse(mailtoUrl);
    
  //   if (await canLaunchUrl(uri)) {
  //     await launchUrl(uri);
  //   } else {
  //     throw Exception('Tidak dapat membuka aplikasi email');
  //   }
  // }

  // -------------------------------------------------------------------------------------------------------------------------------------------------------------------
  
  // Future<void> _launchWhatsapp() async {
  //   final String whatsappUrl =
  //       'https://wa.me/${developerWhatsapp.replaceAll('+', '')}?text=${Uri.encodeComponent(_buildMessage())}';
  //   final Uri uri = Uri.parse(whatsappUrl);
    
  //   try {
  //     if (await canLaunchUrl(uri)) {
  //       await launchUrl(uri, mode: LaunchMode.externalApplication);
  //     } else {
  //       // Jangan throw error, coba alternatif lain
  //       await _tryAlternativeWhatsApp();
  //     }
  //   } catch (e) {
  //     // Jangan throw error, coba alternatif lain
  //     await _tryAlternativeWhatsApp();
  //   }
  // }
  
  // Future<void> _tryAlternativeWhatsApp() async {
  //   // Coba berbagai alternatif URL WhatsApp
  //   final List<String> whatsappAlternatives = [
  //     'whatsapp://send?phone=${developerWhatsapp}&text=${Uri.encodeComponent(_buildMessage())}',
  //     'https://api.whatsapp.com/send?phone=${developerWhatsapp}&text=${Uri.encodeComponent(_buildMessage())}',
  //     'https://web.whatsapp.com/send?phone=${developerWhatsapp}&text=${Uri.encodeComponent(_buildMessage())}',
  //   ];
    
  //   for (String url in whatsappAlternatives) {
  //     try {
  //       final Uri uri = Uri.parse(url);
  //       if (await canLaunchUrl(uri)) {
  //         await launchUrl(uri, mode: LaunchMode.externalApplication);
  //         return; // Berhasil, keluar dari loop
  //       }
  //     } catch (e) {
  //       // Continue ke alternatif berikutnya
  //       continue;
  //     }
  //   }
    
  //   // Jika semua gagal, tidak throw error untuk demo
  //   // Bisa tambahkan log untuk debugging tapi tidak tampil ke user
  //   print('WhatsApp tidak dapat dibuka, tapi untuk demo tetap sukses');
  // }
  
  // String _buildMessage() {
  //   return 'Pesan dari FloodAware App\n\n'
  //          'Nama: ${nameController.text}\n'
  //          'Email: ${emailController.text}\n\n'
  //          'Pesan:\n${messageController.text}';
  // }

    Future<void> _launchWhatsapp() async {
    final String message = _buildMessage();
    final String encodedMessage = Uri.encodeComponent(message);
    
    // Coba berbagai format URL WhatsApp
    List<String> whatsappUrls = [];
    
    if (Platform.isAndroid) {
      whatsappUrls = [
        'whatsapp://send?phone=$developerWhatsapp&text=$encodedMessage',
        'https://wa.me/$developerWhatsapp?text=$encodedMessage',
        'https://api.whatsapp.com/send?phone=$developerWhatsapp&text=$encodedMessage',
      ];
    } else if (Platform.isIOS) {
      whatsappUrls = [
        'whatsapp://send?phone=$developerWhatsapp&text=$encodedMessage',
        'https://wa.me/$developerWhatsapp?text=$encodedMessage',
      ];
    } else {
      // Web atau platform lain
      whatsappUrls = [
        'https://wa.me/$developerWhatsapp?text=$encodedMessage',
        'https://web.whatsapp.com/send?phone=$developerWhatsapp&text=$encodedMessage',
      ];
    }
    
    bool launched = false;
    String? lastError;
    
    for (String url in whatsappUrls) {
      try {
        final Uri uri = Uri.parse(url);
        print('Trying to launch: $url'); // Debug log
        
        if (await canLaunchUrl(uri)) {
          await launchUrl(
            uri, 
            mode: LaunchMode.externalApplication,
          );
          launched = true;
          break;
        }
      } catch (e) {
        lastError = e.toString();
        print('Failed to launch $url: $e'); // Debug log
        continue;
      }
    }
    
    if (!launched) {
      // Jika semua URL gagal, coba buka WhatsApp tanpa pesan
      try {
        final Uri fallbackUri = Uri.parse('whatsapp://');
        if (await canLaunchUrl(fallbackUri)) {
          await launchUrl(fallbackUri, mode: LaunchMode.externalApplication);
          
          // Tampilkan dialog instruksi manual
          Get.dialog(
            AlertDialog(
              title: const Text('WhatsApp Terbuka'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('WhatsApp telah terbuka. Silakan:'),
                  const SizedBox(height: 8),
                  Text('1. Cari kontak: $developerWhatsapp'),
                  const SizedBox(height: 4),
                  const Text('2. Kirim pesan berikut:'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      message,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Get.back(),
                  child: const Text('Mengerti'),
                ),
              ],
            ),
          );
        } else {
          throw Exception('WhatsApp tidak terinstall atau tidak dapat dibuka');
        }
      } catch (e) {
        throw Exception('WhatsApp tidak dapat dibuka: ${lastError ?? e}');
      }
    }
  }
  
  String _buildMessage() {
    return '''Halo! Saya menghubungi Anda melalui FloodAware App.

    Nama: ${nameController.text}
    Email: ${emailController.text}

    Pesan:
    ${messageController.text}

    Terima kasih!''';
  }
  
  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    messageController.dispose();
    super.onClose();
  }
}