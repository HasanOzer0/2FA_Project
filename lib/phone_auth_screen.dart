import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PhoneAuthScreen extends StatefulWidget {
  final bool isForVerification;

  const PhoneAuthScreen({Key? key, this.isForVerification = false}) : super(key: key);

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _smsController = TextEditingController();

  String? _verificationId;
  bool _codeSent = false;
  bool _loading = false;

  Future<void> _verifyPhone() async {
    setState(() {
      _loading = true;
    });

    await _auth.verifyPhoneNumber(
      phoneNumber: _phoneController.text.trim(),
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Android otomatik doğrulama
        await _auth.signInWithCredential(credential);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Otomatik giriş başarılı!")),
        );
        setState(() {
          _loading = false;
        });
      },
      verificationFailed: (FirebaseAuthException e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Doğrulama başarısız: ${e.message}")),
        );
        setState(() {
          _loading = false;
        });
      },
      codeSent: (String verificationId, int? resendToken) {
        setState(() {
          _verificationId = verificationId;
          _codeSent = true;
          _loading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Kod gönderildi!")),
        );
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        _verificationId = verificationId;
        setState(() {
          _loading = false;
        });
      },
    );
  }

  Future<void> _signInWithCode() async {
    if (_verificationId == null) return;

    try {
      setState(() {
        _loading = true;
      });

      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: _smsController.text.trim(),
      );

      if (widget.isForVerification) {
        // Sadece doğrulama: mevcut kullanıcıya telefon numarasını bağla
        await FirebaseAuth.instance.currentUser?.updatePhoneNumber(credential);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Telefon başarıyla doğrulandı!")),
        );
      } else {
        // Giriş için
        await _auth.signInWithCredential(credential);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Başarıyla giriş yapıldı!")),
        );
      }

      setState(() {
        _loading = false;
      });

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("İşlem başarısız: $e")),
      );
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Telefon ile Giriş")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
          children: [
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: "Telefon (+90...)"),
              keyboardType: TextInputType.phone,
            ),
            if (_codeSent) ...[
              TextField(
                controller: _smsController,
                decoration: const InputDecoration(labelText: "SMS Kodu"),
              ),
              ElevatedButton(
                onPressed: _signInWithCode,
                child: const Text("Kodu Doğrula"),
              ),
            ] else
              ElevatedButton(
                onPressed: _verifyPhone,
                child: const Text("Kodu Gönder"),
              ),
          ],
        ),
      ),
    );
  }
}