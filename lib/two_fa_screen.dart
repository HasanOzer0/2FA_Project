import 'package:flutter/material.dart';
import 'package:auth_otp/auth_otp.dart';

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: QRCodePage(),
  ));
}

class QRCodePage extends StatefulWidget {
  const QRCodePage({super.key});

  @override
  State<QRCodePage> createState() => _QRCodePageState();
}

class _QRCodePageState extends State<QRCodePage> {
  String secret = AuthOTP.createSecret();
  final String appName = "TOTP_App"; // Uygulama adı, istediğin gibi değiştirebilirsin

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Auth TOTP Flutter Package", style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.green,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const Center(
            child: Text(
              "Scan this QR code or copy the secret code to your authenticator app.\nThen click continue to verify.",
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          Image.network(
            AuthOTP.getQRCodeUrl(appName: appName, secretKey: secret),
            height: 200,
            width: 200,
          ),
          const SizedBox(height: 20),
          TextField(
            controller: TextEditingController(text: secret),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              labelText: 'Secret Code',
            ),
            readOnly: true,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => VerificationPage(secret: secret)),
              );
            },
            child: const Text("Continue to Verify"),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(() {
            secret = AuthOTP.createSecret();
          });
        },
        child: const Icon(Icons.refresh),
        tooltip: 'Generate New Secret',
      ),
    );
  }
}

class VerificationPage extends StatefulWidget {
  final String secret;
  const VerificationPage({super.key, required this.secret});

  @override
  State<VerificationPage> createState() => _VerificationPageState();
}

class _VerificationPageState extends State<VerificationPage> {
  String code = "";

  void _verifyCode() {
    final isValid = AuthOTP.verifyCode(secretKey: widget.secret, totpCode: code.trim());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isValid ? "Congratulations, TOTP is correct" : "Oops, TOTP is incorrect"),
        backgroundColor: isValid ? Colors.green : Colors.red,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Verify TOTP", style: TextStyle(color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.green,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Enter TOTP Code',
              ),
              onChanged: (value) {
                setState(() {
                  code = value;
                });
              },
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _verifyCode,
              child: const Text("Verify"),
            ),
          ],
        ),
      ),
    );
  }
}
