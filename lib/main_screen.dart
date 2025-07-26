import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:auth_otp/auth_otp.dart';
import 'package:flutter/services.dart';


import 'add_code_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  final User user;
  final VoidCallback onLogout;

  const MainScreen({Key? key, required this.user, required this.onLogout}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late User _currentUser;
  List<Map<String, dynamic>> _twoFACodes = [];
  Map<String, String> _generatedCodes = {};
  Map<String, bool> _copiedStatus = {}; // Kopyalama durumu
  late final StreamSubscription _timer;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _load2FACodes();
    _startCodeRefresh();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _load2FACodes() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(_currentUser.uid)
        .collection('twoFACodes')
        .get();

    final codes = snapshot.docs.map((doc) {
      final data = doc.data();
      return {
        'id': doc.id,
        'accountName': data['accountName'] ?? '',
        'secret': data['secret'] ?? '',
      };
    }).toList();

    setState(() {
      _twoFACodes = codes;
      _copiedStatus = {for (var c in codes) c['id']: false};
    });

    _generateAllCodes();
  }

  void _generateAllCodes() {
    final Map<String, String> newCodes = {};

    for (var code in _twoFACodes) {
      final secret = code['secret'];
      try {
        final totpCode = AuthOTP.generateTOTPCode(
          secretKey: secret,
          interval: 30,
        );
        newCodes[code['id']] = totpCode;
      } catch (e) {
        newCodes[code['id']] = 'Invalid secret';
      }
    }

    setState(() {
      _generatedCodes = newCodes;
    });
  }

  void _startCodeRefresh() {
    _timer = Stream.periodic(const Duration(seconds: 1)).listen((_) {
      _generateAllCodes();
      setState(() {});
    });
  }

  Future<void> _openAddCodeScreen() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddCodeScreen(userId: _currentUser.uid)),
    );
    if (result == true) {
      await _load2FACodes();
    }
  }

  Future<void> _deleteCode(String docId) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .collection('twoFACodes')
          .doc(docId)
          .delete();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kod silindi')),
      );

      setState(() {
        _twoFACodes.removeWhere((code) => code['id'] == docId);
        _generatedCodes.remove(docId);
        _copiedStatus.remove(docId);
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Silme hatası: $e')),
      );
    }
  }

  int _secondsElapsed() {
    return DateTime.now().second % 30;
  }

  void _copyCode(String id, String code) {
    Clipboard.setData(ClipboardData(text: code));
    setState(() {
      _copiedStatus[id] = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Kod kopyalandı')),
    );
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _copiedStatus[id] = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ana Ekran')),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blueAccent, Colors.lightBlueAccent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Text(
                      (_currentUser.email ?? 'K').substring(0, 1).toUpperCase(),
                      style: const TextStyle(fontSize: 24, color: Colors.blueAccent),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _currentUser.email ?? 'Kullanıcı',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Hoş geldin!',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person, color: Colors.blueAccent),
                    title: const Text('Profil'),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ProfileScreen()),
                      );
                    },
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    tileColor: Colors.grey.shade100,
                    hoverColor: Colors.blue.shade50,
                  ),
                  const SizedBox(height: 4),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.redAccent),
                    title: const Text('Çıkış Yap'),
                    onTap: () async {
                      Navigator.pop(context);
                      await FirebaseAuth.instance.signOut();
                      widget.onLogout();
                    },
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    tileColor: Colors.grey.shade100,
                    hoverColor: Colors.red.shade50,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Hoş geldin, ${_currentUser.email ?? "Kullanıcı"} 👋',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Aşağıda kaydettiğin hesaplara ait canlı kodlarını görebilirsin.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),

              const SizedBox(height: 24),
              if (_twoFACodes.isNotEmpty) ...[
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _twoFACodes.length,
                  itemBuilder: (context, index) {
                    final code = _twoFACodes[index];
                    final totpCode = _generatedCodes[code['id']] ?? '...';
                    final isCopied = _copiedStatus[code['id']] ?? false;

                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 6,
                      shadowColor: Colors.blueAccent.withOpacity(0.3),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                code['accountName'],
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              totpCode,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 2),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: CustomPaint(
                                painter: CountdownPainter(_secondsElapsed() / 30),
                              ),
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap: () => _copyCode(code['id'], totpCode),
                              onLongPress: () => _copyCode(code['id'], totpCode),
                              child: Icon(
                                Icons.copy,
                                color: isCopied ? Colors.blueAccent : Colors.green,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Silme Onayı'),
                                    content: const Text('Bu kodu silmek istediğinize emin misiniz?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.of(ctx).pop(),
                                        child: const Text('İptal'),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          Navigator.of(ctx).pop();
                                          _deleteCode(code['id']);
                                        },
                                        child: const Text('Sil', style: TextStyle(color: Colors.red)),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ] else
                const Text('Henüz kayıtlı 2FA kodun yok.'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _openAddCodeScreen,
                child: const Text('Yeni Kod Ekle'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CountdownPainter extends CustomPainter {
  final double progress; // 0.0 - 1.0 arası

  CountdownPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final Paint background = Paint()
      ..color = Colors.grey.shade300
      ..style = PaintingStyle.fill;

    // progress: 0.0 (süre başında) -> 1.0 (süre sonunda)
    // Süre azaldıkça renk değişecek:
    // 0-20 sn arası mavi, 20-25 sn arası turuncu, 25-30 sn arası kırmızı

    final secondsElapsed = (progress * 30).round();

    Color fgColor;
    if (secondsElapsed < 20) {
      fgColor = Colors.blueAccent;
    } else if (secondsElapsed < 25) {
      fgColor = Colors.orange;
    } else {
      fgColor = Colors.red;
    }

    final Paint foreground = Paint()
      ..color = fgColor
      ..style = PaintingStyle.fill;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2;

    canvas.drawCircle(center, radius, background);

    final double sweepAngle = 2 * pi * progress;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(rect, -pi / 2, sweepAngle, true, foreground);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
