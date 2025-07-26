import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:_2fa_app/qr_code_scanner.dart';

class AddCodeScreen extends StatefulWidget {
  final String userId;
  const AddCodeScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<AddCodeScreen> createState() => _AddCodeScreenState();
}

class _AddCodeScreenState extends State<AddCodeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final TextEditingController _accountNameController = TextEditingController();
  final TextEditingController _secretController = TextEditingController();

  bool _accountValid = false;
  bool _secretValid = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    _accountNameController.addListener(() {
      setState(() {
        _accountValid = _accountNameController.text.trim().isNotEmpty;
      });
    });

    _secretController.addListener(() {
      setState(() {
        _secretValid = _secretController.text.trim().length >= 8;
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _accountNameController.dispose();
    _secretController.dispose();
    super.dispose();
  }

  Future<void> _saveManualCode() async {
    final accountName = _accountNameController.text.trim();
    final secret = _secretController.text.trim();

    if (!_accountValid || !_secretValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen geçerli değerler giriniz.')),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .collection('twoFACodes')
          .add({
        'accountName': accountName,
        'secret': secret,
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kod başarıyla eklendi!')),
      );

      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kaydetme hatası: $e')),
      );
    }
  }

  Future<void> _startQRScan() async {
    var status = await Permission.camera.status;
    if (!status.isGranted) {
      status = await Permission.camera.request();
      if (!status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kamera izni gerekli')),
        );
        return;
      }
    }

    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QRScannerScreen()),
    );

    if (result != null) {
      final parsed = _parseOtpauthUrl(result);
      if (parsed != null) {
        setState(() {
          _accountNameController.text = parsed['accountName'] ?? '';
          _secretController.text = parsed['secret'] ?? '';
          _tabController.animateTo(0);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('QR kod başarıyla okundu')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('QR koddan bilgi alınamadı')),
        );
      }
    }
  }

  Map<String, String>? _parseOtpauthUrl(String url) {
    try {
      final uri = Uri.parse(url);
      if (uri.scheme != 'otpauth') return null;
      final accountName = uri.pathSegments.isNotEmpty ? uri.pathSegments[0] : '';
      final secret = uri.queryParameters['secret'];
      return {
        'accountName': accountName,
        'secret': secret ?? '',
      };
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('2FA Kodu Ekle'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Manuel Giriş'),
            Tab(text: 'QR ile Tara'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _accountNameController,
                  decoration: InputDecoration(
                    labelText: 'Hesap Adı',
                    suffixIcon: Icon(
                      _accountValid ? Icons.check_circle : Icons.error,
                      color: _accountValid ? Colors.green : Colors.red,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _accountValid ? Colors.green : Colors.red),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _accountValid ? Colors.green : Colors.red, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _secretController,
                  decoration: InputDecoration(
                    labelText: 'Secret Key',
                    suffixIcon: Icon(
                      _secretValid ? Icons.check_circle : Icons.error,
                      color: _secretValid ? Colors.green : Colors.red,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _secretValid ? Colors.green : Colors.red),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: _secretValid ? Colors.green : Colors.red, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _saveManualCode,
                  child: const Text('Kaydet'),
                ),
              ],
            ),
          ),
          Center(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('QR Kod Tara'),
              onPressed: _startQRScan,
            ),
          ),
        ],
      ),
    );
  }
}
