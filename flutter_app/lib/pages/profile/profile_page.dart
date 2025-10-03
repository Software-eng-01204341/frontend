// lib/pages/profile_page.dart
import 'dart:async';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import '../../components/bottom_nav.dart';
import '../app_shell.dart';
import '../home_page.dart';
import 'role_page.dart';
import 'allergies.dart';

/// ------------------------------
/// Data models & Mock API
/// ------------------------------
class Profile {
  final String id;
  final String username;
  final String phoneNumber;
  final String firstName;
  final String lastName;
  final String name;
  final String email;
  final String avatarUrl;
  final Uint8List? avatarBytes; // ใช้เมื่อต้องการแสดงรูปจากเครื่อง (mock upload)

  const Profile({
    required this.id,
    required this.username,
    required this.phoneNumber,
    required this.firstName,
    required this.lastName,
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
  static String _myUsername = 'dek_tumtim';
  static String _myPhoneNumber = '+66 81 234 5678';

  static const List<String> sampleAvatars = [
    'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1547425260-76bcadfb4f2c?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1502685104226-ee32379fefbe?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1545996124-0501ebae84d5?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1541534401786-2077eed87a74?q=80&w=800&auto=format&fit=crop',
  ];

  // --- Allergies storage (mock) ---
  static List<String> _foodAllergies = <String>['Peanut', 'Shrimp'];
  static List<String> _healthAllergies = <String>['Asthma'];

  /// จำลองการเรียก API เพื่อดึงโปรไฟล์ผู้ใช้ (ถ้า userId == null คือโปรไฟล์ของฉัน)
  static Future<Profile> fetchProfile({String? userId}) async {
    await Future.delayed(const Duration(milliseconds: 800));

    if (userId != null && userId.isNotEmpty) {
      // โปรไฟล์ของผู้ใช้อื่น (mock)
      return Profile(
        id: userId,
        username: 'guest_${userId.substring(0, userId.length > 6 ? 6 : userId.length)}',
        phoneNumber: '—',
        firstName: 'Guest',
        lastName: 'User',
        name: 'Guest User',
        email: 'guest.${userId}@example.com',
        avatarUrl:
            'https://images.unsplash.com/photo-1502685104226-ee32379fefbe?q=80&w=800&auto=format&fit=crop',
      );
    }

    // โปรไฟล์ของฉัน (mock)
    return Profile(
      id: 'me',
      username: _myUsername,
      phoneNumber: _myPhoneNumber,
      firstName: 'Dekyingtumtim',
      lastName: 'NaUniCom',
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

  static Future<void> updateMyUsername(String newUsername) async {
    await Future.delayed(const Duration(milliseconds: 600));
    _myUsername = newUsername.trim();
  }

  static Future<void> updateMyPhoneNumber(String newPhone) async {
    await Future.delayed(const Duration(milliseconds: 600));
    _myPhoneNumber = newPhone.trim();
  }
  // --- Allergies Mock API ---
  static Future<Map<String, List<String>>> fetchAllergies() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return {
      'food': List<String>.from(_foodAllergies),
      'conditions': List<String>.from(_healthAllergies),
    };
  }

  static Future<void> updateAllergies({
    required List<String> foods,
    required List<String> conditions,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _foodAllergies = List<String>.from(foods);
    _healthAllergies = List<String>.from(conditions);
  }

  static Future<void> addFoodAllergy(String item) async {
    final t = item.trim();
    if (t.isEmpty) return;
    await Future.delayed(const Duration(milliseconds: 150));
    if (!_foodAllergies.contains(t)) _foodAllergies.add(t);
  }

  static Future<void> removeFoodAllergy(String item) async {
    await Future.delayed(const Duration(milliseconds: 150));
    _foodAllergies.remove(item);
  }

  static Future<void> addHealthAllergy(String item) async {
    final t = item.trim();
    if (t.isEmpty) return;
    await Future.delayed(const Duration(milliseconds: 150));
    if (!_healthAllergies.contains(t)) _healthAllergies.add(t);
  }

  static Future<void> removeHealthAllergy(String item) async {
    await Future.delayed(const Duration(milliseconds: 150));
    _healthAllergies.remove(item);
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
  @override
  void initState() {
    _future = ProfileApi.fetchProfile(userId: widget.userId);
    super.initState();
  }
  ImageProvider<Object>? _avatarProvider(Profile profile, String displayAvatar) {
    if (profile.avatarBytes != null) {
      return MemoryImage(profile.avatarBytes!);
    }
    if (displayAvatar.isNotEmpty) {
      return NetworkImage(displayAvatar);
    }
    return null;
  }
  late Future<Profile> _future;

  final _usernameReg = RegExp(r'^[a-zA-Z0-9_]{3,20}$');
  final _phoneReg = RegExp(r'^[+0-9()\-\s]{6,20}$');
  bool _isValidPhone(String v) => _phoneReg.hasMatch(v.trim());

  Future<void> _editUsername(String current) async {
    final ctrl = TextEditingController(text: current);
    String? error;

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Center(
                child: Container(
                  width: MediaQuery.of(ctx).size.width * 0.85,
                  margin: const EdgeInsets.symmetric(vertical: 40),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text(
                        'Change username',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: ctrl,
                        autofocus: true,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          hintText: 'your username',
                          filled: true,
                          fillColor: Color(0xFFF6F6F6),
                          contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                            borderSide: BorderSide(color: Colors.black26),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                            borderSide: BorderSide(color: Colors.black87, width: 1.2),
                          ),
                          errorText: error,
                        ),
                        onChanged: (v) {
                          setState(() {
                            error = null;
                          });
                        },
                        onSubmitted: (v) async {
                          final nv = v.trim();
                          if (nv.isNotEmpty && nv != current) {
                            await ProfileApi.updateMyUsername(nv);
                            if (context.mounted) Navigator.pop(ctx, nv);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.black54),
                              foregroundColor: Colors.black87,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black87,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: (ctrl.text.trim().isNotEmpty && ctrl.text.trim() != current)
                                ? () async {
                                    final nv = ctrl.text.trim();
                                    await ProfileApi.updateMyUsername(nv);
                                    if (context.mounted) Navigator.pop(ctx, nv);
                                  }
                                : null,
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (result != null && result.isNotEmpty && result != current) {
      if (!mounted) return;
      setState(() {
        _future = ProfileApi.fetchProfile(userId: widget.userId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Username updated')),
      );
    }
  }

  Future<void> _editPhoneNumber(String current) async {
    final ctrl = TextEditingController(text: current);
    String? error;

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Center(
                child: Container(
                  width: MediaQuery.of(ctx).size.width * 0.85,
                  margin: const EdgeInsets.symmetric(vertical: 40),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Text(
                        'Change phone number',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: ctrl,
                        autofocus: true,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          hintText: '+66 8x xxx xxxx',
                          filled: true,
                          fillColor: Color(0xFFF6F6F6),
                          contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                            borderSide: BorderSide(color: Colors.black26),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                            borderSide: BorderSide(color: Colors.black87, width: 1.2),
                          ),
                          errorText: error,
                        ),
                        onChanged: (v) {
                          setState(() { error = null; });
                        },
                        onSubmitted: (v) async {
                          final nv = v.trim();
                          if (_isValidPhone(nv) && nv != current) {
                            await ProfileApi.updateMyPhoneNumber(nv);
                            if (context.mounted) Navigator.pop(ctx, nv);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.black54),
                              foregroundColor: Colors.black87,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.black87,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: (_isValidPhone(ctrl.text.trim()) && ctrl.text.trim() != current)
                                ? () async {
                                    final nv = ctrl.text.trim();
                                    await ProfileApi.updateMyPhoneNumber(nv);
                                    if (context.mounted) Navigator.pop(ctx, nv);
                                  }
                                : null,
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (result != null && result.isNotEmpty && result != current) {
      if (!mounted) return;
      setState(() { _future = ProfileApi.fetchProfile(userId: widget.userId); });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phone number updated')),
      );
    }
  }

  void _onDockTap(BuildContext context, int index) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => AppShell(initialIndex: index)),
    );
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
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const HomePage()),
            );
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

          // ใช้ข้อมูลจาก Mock API เท่านั้น (ไม่ใช้ค่า initial*)
          final displayName = profile.name.trim();
          final displayUsername = profile.username.trim();
          final displayAvatar = profile.avatarUrl;

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundImage: _avatarProvider(profile, displayAvatar),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      displayUsername.isNotEmpty ? '@$displayUsername' : '@—',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                    if (isMyProfile) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(0xFFF0F0F0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.edit, size: 16, color: Colors.black54),
                          padding: EdgeInsets.zero,
                          tooltip: 'Change username',
                          onPressed: () => _editUsername(profile.username),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                // Phone number row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      profile.phoneNumber.isNotEmpty ? profile.phoneNumber : '—',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                    if (isMyProfile) ...[
                      const SizedBox(width: 6),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(0xFFF0F0F0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.edit, size: 16, color: Colors.black54),
                          padding: EdgeInsets.zero,
                          tooltip: 'Change phone number',
                          onPressed: () => _editPhoneNumber(profile.phoneNumber),
                        ),
                      ),
                    ],
                  ],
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

                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.perm_identity, color: Colors.black87),
                        title: const Text('User ID', style: TextStyle(fontSize: 16, color: Colors.black)),
                        subtitle: Text(profile.id, style: const TextStyle(fontSize: 14, color: Colors.grey)),
                      ),
                      const Divider(height: 0),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.badge_outlined, color: Colors.black87),
                        title: const Text('First name', style: TextStyle(fontSize: 16, color: Colors.black)),
                        subtitle: Text(profile.firstName, style: const TextStyle(fontSize: 14, color: Colors.grey)),
                      ),
                      const Divider(height: 0),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.badge_outlined, color: Colors.black87),
                        title: const Text('Last name', style: TextStyle(fontSize: 16, color: Colors.black)),
                        subtitle: Text(profile.lastName, style: const TextStyle(fontSize: 14, color: Colors.grey)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F4EA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  padding: EdgeInsets.zero,
                  child: ListTileTheme(
                    data: const ListTileThemeData(
                      dense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16),
                      minVerticalPadding: 12, // ~48px total height
                      horizontalTitleGap: 12,
                      minLeadingWidth: 24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Text(
                            'Personal information',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        const Divider(height: 0, indent: 16, endIndent: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            dense: true,
                            leading: const Icon(Icons.medical_information_outlined, color: Colors.black87, size: 20),
                            title: const Text('Health', style: TextStyle(fontSize: 16, color: Colors.black)),
                            trailing: const Icon(Icons.chevron_right, color: Colors.black),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => AllergiesPage()),
                              );
                            },
                          ),
                        ),
                        const Divider(height: 0, indent: 16, endIndent: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            dense: true,
                            leading: const Icon(Icons.badge_outlined, color: Colors.black87, size: 20),
                            title: const Text('Roles', style: TextStyle(fontSize: 16, color: Colors.black)),
                            trailing: const Icon(Icons.chevron_right, color: Colors.black),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const RolePage()),
                              );
                            },
                          ),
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