import 'package:flutter/material.dart';
import 'home_page.dart';
import 'explore_page.dart';
import 'events_page.dart';
import 'personal_info.dart';
import '../components/bottom_nav.dart';

class PhonePage extends StatefulWidget {
  const PhonePage({super.key});

  static const _brandGreen = Color(0xFF556B2F);
  static const _mintBg = Color(0xFFE6F0E6);

  @override
  State<PhonePage> createState() => _PhonePageState();
}

/// ------------------------------
/// Mock API Models & Service
/// ------------------------------
class MiniProfile {
  final String name;
  final String email;
  final String avatarUrl;
  final String phone;
  const MiniProfile({
    required this.name,
    required this.email,
    required this.avatarUrl,
    required this.phone,
  });
}

class PhoneScreenData {
  final MiniProfile profile;
  const PhoneScreenData({required this.profile});
}

class PhoneApi {
  static String _phone = '+66 88-888-8888';
  static const _avatar = 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=800&auto=format&fit=crop';
  static const _name = 'Dekyingtumtim naunicom';
  static const _email = 'Tumtim@ku.th';

  /// จำลองโหลดข้อมูลจาก API
  static Future<PhoneScreenData> fetchPhoneScreenData() async {
    await Future.delayed(const Duration(milliseconds: 700));
    return PhoneScreenData(
      profile: MiniProfile(
        name: _name,
        email: _email,
        avatarUrl: _avatar,
        phone: _phone,
      ),
    );
  }

  /// จำลองอัปเดตเบอร์โทรในระบบ (คืนค่า true ถ้าสำเร็จ)
  static Future<bool> updatePhone(String newPhone) async {
    await Future.delayed(const Duration(milliseconds: 700));
    // ตัวอย่าง validation ขั้นต่ำ (mock): ต้องยาว >= 8 และมีตัวเลขอย่างน้อย 6 ตัว
    final digits = newPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 6) return false;
    _phone = newPhone.trim();
    return true;
  }
}

class _PhonePageState extends State<PhonePage> {
  final TextEditingController _controller = TextEditingController();
  int _selectedIndex = -1;

  late Future<PhoneScreenData> _future = PhoneApi.fetchPhoneScreenData();
  bool _submitting = false;

  void _goBackToProfile() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const PersonalInfoPage()),
    );
  }

  void _onDockTap(BuildContext context, int index) {
    if (index == _selectedIndex) return;
    switch (index) {
      case 0:
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomePage()));
        break;
      case 1:
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ExplorePage()));
        break;
      case 2:
        break;
      case 3:
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const EventsPage()));
        break;
    }
  }

  Future<void> _submit() async {
    final input = _controller.text.trim();
    if (input.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกเบอร์โทรศัพท์')),
      );
      return;
    }
    setState(() => _submitting = true);
    final ok = await PhoneApi.updatePhone(input);
    setState(() => _submitting = false);
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('อัปเดตเบอร์โทรสำเร็จ')), 
      );
      // รีโหลดข้อมูลให้เห็นเบอร์ใหม่
      setState(() {
        _future = PhoneApi.fetchPhoneScreenData();
      });
      // กลับหน้า Personal Info
      _goBackToProfile();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('หมายเลขไม่ถูกต้อง กรุณาลองใหม่')), 
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: FutureBuilder<PhoneScreenData>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('เกิดข้อผิดพลาดในการโหลดข้อมูล'),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => setState(() => _future = PhoneApi.fetchPhoneScreenData()),
                        child: const Text('ลองอีกครั้ง'),
                      ),
                    ],
                  ),
                );
              }

              final data = snapshot.data!;
              // sync ค่าเริ่มต้นของช่องกรอกให้เท่ากับเบอร์ปัจจุบัน (ครั้งแรกเท่านั้น)
              if (_controller.text.isEmpty) {
                _controller.text = data.profile.phone;
              }

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.black87),
                          onPressed: _goBackToProfile,
                        ),
                        const Expanded(
                          child: Center(
                            child: Text(
                              'Personal Information',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 24,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Profile avatar
                    CircleAvatar(
                      radius: 64,
                      backgroundImage: NetworkImage(data.profile.avatarUrl),
                    ),
                    const SizedBox(height: 16),

                    // Name & email
                    Text(
                      data.profile.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      data.profile.email,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Card with input
                    Container(
                      decoration: BoxDecoration(
                        color: PhonePage._mintBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.all(18),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.black26, width: 1.0),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Center(
                              child: Text(
                                'Enter your new phone number',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 18,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Center(
                              child: Text(
                                'Current: ' + data.profile.phone,
                                style: const TextStyle(fontSize: 13, color: Colors.black54),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _controller,
                              textAlign: TextAlign.center,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                hintText: 'your phone number here',
                                contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(30),
                                  borderSide: const BorderSide(color: Colors.black26),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(30),
                                  borderSide: const BorderSide(color: Colors.black87, width: 1.2),
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF6F6F6),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Confirm button
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.black87,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: _submitting ? null : _submit,
                                  child: _submitting
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                        )
                                      : const Text('Confirm'),
                                ),
                                const SizedBox(width: 16),
                                // Cancel button
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: Colors.black54),
                                    padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    foregroundColor: Colors.black87,
                                  ),
                                  onPressed: _submitting ? null : _goBackToProfile,
                                  child: const Text('Cancel'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
      bottomNavigationBar: BottomDockNav(
        index: -1,
        onTap: (i) => _onDockTap(context, i),
        items: const [
          BottomDockItem(icon: Icons.home_filled, label: 'Home'),
          BottomDockItem(icon: Icons.search_rounded, label: 'Explore'),
          BottomDockItem(icon: Icons.add_rounded, label: 'Add'),
          BottomDockItem(icon: Icons.event_rounded, label: 'Events'),
        ],
      ),
    );
  }
}