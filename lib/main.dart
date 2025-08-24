import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'attendance_form.dart'; // Import the separated file

void main() {
  runApp(const AttendanceApp());
}

/// ==================== APP ROOT ====================
class AttendanceApp extends StatelessWidget {
  const AttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'College Attendance',
      theme: ThemeData(primarySwatch: Colors.blue),
      initialRoute: '/',
      routes: {
        '/': (context) => const QrCodeScreen(),
        '/form': (context) => const AttendanceForm(),
      },
      debugShowCheckedModeBanner: false,
    );
  }
}

/// ==================== QR CODE SCREEN ====================
class QrCodeScreen extends StatefulWidget {
  const QrCodeScreen({super.key});

  @override
  State<QrCodeScreen> createState() => _QrCodeScreenState();
}

class _QrCodeScreenState extends State<QrCodeScreen> {
  // Updated URL with port 5600 for local development
  final String webAppUrl = 'http://localhost:5600/#/form';  // CHANGED THIS LINE

  @override
  Widget build(BuildContext context) {
    const double space4 = 16.0;
    const double space6 = 24.0;
    const double space8 = 32.0;
    const double radiusLg = 12.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan to Open Form')),
      body: Padding(
        padding: const EdgeInsets.all(space6), // 24.0 padding
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Scan QR to open attendance form',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: space8),

            // QR Code
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(radiusLg),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: QrImageView(
                data: webAppUrl,
                version: QrVersions.auto,
                size: 250.0,
                gapless: true,
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
              ),
            ),
            const SizedBox(height: space6),

            // URL text
            Text(
              webAppUrl,
              style: const TextStyle(
                color: Colors.blue,
                decoration: TextDecoration.underline,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: space8),

            // Manual navigation
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                padding: const EdgeInsets.symmetric(
                  horizontal: space8,
                  vertical: space4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.pushNamed(context, '/form');
              },
              child: const Text(
                'Open Form Locally',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}