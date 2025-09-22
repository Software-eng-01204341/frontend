// lib/pages/profile_page.dart
import 'dart:async';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import '../components/bottom_nav.dart';
import 'app_shell.dart';
import 'personal_info.dart';
import 'home_page.dart';
import 'change_username_page.dart';

/// ------------------------------
/// Data models & Mock API
/// ------------------------------
class Profile {
  final String id;
  final String username;
  final String name;
  final String email;
  final String avatarUrl;
  final Uint8List? avatarBytes; // ใช้เมื่อต้องการแสดงรูปจากเครื่อง (mock upload)

  const Profile({
    required this.id,
    required this.username,
    required this.name,
    required this.email,
    required this.avatarUrl,
    this.avatarBytes,
  });
}

class ProfileApi {
  static String _myAvatarUrl =
      'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=800&auto=format&fit=crop';
  static Uint8List? _myAvatarBytes; // เก็บรูปจากเครื่องที่อัปโหลด (mock)

  static const List<String> sampleAvatars = [
    'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1547425260-76bcadfb4f2c?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1502685104226-ee32379fefbe?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1545996124-0501ebae84d5?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1541534401786-2077eed87a74?q=80&w=800&auto=format&fit=crop',
  ];

  /// จำลองการเรียก API เพื่อดึงโปรไฟล์ผู้ใช้ (ถ้า userId == null คือโปรไฟล์ของฉัน)
  static Future<Profile> fetchProfile({String? userId}) async {
    await Future.delayed(const Duration(milliseconds: 800));

    if (userId != null && userId.isNotEmpty) {
      // โปรไฟล์ของผู้ใช้อื่น (mock)
      return Profile(
        id: userId,
        username: 'guest_${userId.substring(0, userId.length.clamp(0, 6))}',
        name: 'Guest User',
        email: 'guest.${userId}@example.com',
        avatarUrl:
            'https://images.unsplash.com/photo-1502685104226-ee32379fefbe?q=80&w=800&auto=format&fit=crop',
      );
    }

    // โปรไฟล์ของฉัน (mock)
    return Profile(
      id: 'me',
      username: 'dek_tumtim',
      name: 'Dekyingtumtim NaUniCom',
      email: 'tumtim@ku.th',
      avatarUrl: _myAvatarBytes == null ? _myAvatarUrl : '',
      avatarBytes: _myAvatarBytes,
    );
  }

  static Future<void> updateMyAvatar(String newUrl) async {
    // จำลองการอัปโหลด/อัปเดต avatar ด้วยดีเลย์สั้น ๆ
    await Future.delayed(const Duration(milliseconds: 600));
    _myAvatarUrl = newUrl;
  }

  static Future<void> updateMyAvatarBytes(Uint8List bytes) async {
    await Future.delayed(const Duration(milliseconds: 600));
    _myAvatarBytes = bytes;
  }
}

class ProfilePage extends StatefulWidget {
  /// null = my profile (editable)
  final String? userId;

  /// Optional initial values (used when navigating from other pages)
  final String? initialUsername;
  final String? initialName;
  final String? initialAvatarUrl;

  const ProfilePage({
    super.key,
    this.userId,
    this.initialUsername,
    this.initialName,
    this.initialAvatarUrl,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<Profile> _future;

  void _onDockTap(BuildContext context, int index) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => AppShell(initialIndex: index)),
    );
  }

  @override
  void initState() {
    super.initState();
    _future = ProfileApi.fetchProfile(userId: widget.userId);
  }

  Future<void> _changePhoto() async {
    if (!mounted) return;
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Upload from device'),
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await _pickFromDevice();
                  },
                ),
              ),
              const SizedBox(height: 12),
              const Text('Choose profile picture',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: ProfileApi.sampleAvatars.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemBuilder: (context, index) {
                  final url = ProfileApi.sampleAvatars[index];
                  return InkWell(
                    onTap: () => Navigator.of(context).pop(url),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(url, fit: BoxFit.cover),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.link),
                  label: const Text('Use custom image URL'),
                  onPressed: () async {
                    final ctrl = TextEditingController();
                    final url = await showDialog<String>(
                      context: context,
                      builder: (dctx) {
                        return AlertDialog(
                          title: const Text('Enter image URL'),
                          content: TextField(
                            controller: ctrl,
                            decoration: const InputDecoration(
                              hintText: 'https://...',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dctx),
                              child: const Text('Cancel'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(dctx, ctrl.text.trim()),
                              child: const Text('Use'),
                            ),
                          ],
                        );
                      },
                    );
                    if (url != null && url.isNotEmpty) {
                      if (context.mounted) {
                        Navigator.of(context).pop(url);
                      }
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (selected != null && selected.isNotEmpty) {
      await ProfileApi.updateMyAvatar(selected);
      if (!mounted) return;
      setState(() {
        _future = ProfileApi.fetchProfile(userId: widget.userId);
      });
    }
  }

  Future<void> _pickFromDevice() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    await ProfileApi.updateMyAvatarBytes(bytes);
    if (!mounted) return;
    setState(() {
      _future = ProfileApi.fetchProfile(userId: widget.userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMyProfile = widget.userId == null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'Profile',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF006400),
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context); // กลับไป route เดิมที่อยู่ใต้ AppShell
            } else {
              // เผื่อกรณีเปิดมาจาก deep link หรือไม่มีอะไรให้ pop
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => AppShell(initialIndex: 0)),
              );
            }
          },
        ),
      ),
      body: FutureBuilder<Profile>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('เกิดข้อผิดพลาดในการโหลดข้อมูลโปรไฟล์'),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => setState(() {
                        _future = ProfileApi.fetchProfile(userId: widget.userId);
                      }),
                      child: const Text('ลองอีกครั้ง'),
                    ),
                  ],
                ),
              ),
            );
          }

          final profile = snapshot.data!;

          // ให้ค่าจาก initial* เป็น fallback หาก mock ไม่มีค่า (เผื่อกรณีต่อ API จริงแล้วบาง field ว่าง)
          final displayName = (profile.name.isNotEmpty
                  ? profile.name
                  : (widget.initialName ?? '—'))
              .trim();
          final displayUsername = (profile.username.isNotEmpty
                  ? profile.username
                  : (widget.initialUsername ?? '—'))
              .trim();
          final displayAvatar = profile.avatarUrl.isNotEmpty
              ? profile.avatarUrl
              : (widget.initialAvatarUrl ?? '');

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundImage: profile.avatarBytes != null
                      ? MemoryImage(profile.avatarBytes!)
                      : (displayAvatar.isNotEmpty ? NetworkImage(displayAvatar) : null) as ImageProvider<Object>?,
                  child: (profile.avatarBytes == null && displayAvatar.isEmpty)
                      ? const Icon(Icons.person, size: 48)
                      : null,
                ),
                if (isMyProfile) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _changePhoto,
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Change photo'),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                ],
                Text(
                  displayName.isNotEmpty ? displayName : '—',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  displayUsername.isNotEmpty ? '@$displayUsername' : '@—',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 6),
                // NEW: email จาก mock API
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.email_outlined, size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      profile.email,
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),

                const SizedBox(height: 32),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F4EA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      // เปลี่ยน username ได้เฉพาะโปรไฟล์ของฉัน
                      ListTile(
                        enabled: isMyProfile,
                        leading: const Icon(Icons.edit, color: Color(0xFF006400)),
                        title: const Text('Change username'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: isMyProfile
                            ? () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) => ChangeUsernamePage()),
                                );
                              }
                            : null,
                      ),
                      const Divider(height: 1, thickness: 1),
                      ListTile(
                        leading: const Icon(Icons.person, color: Color(0xFF006400)),
                        title: const Text('Personal information'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const PersonalInfoPage()),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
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