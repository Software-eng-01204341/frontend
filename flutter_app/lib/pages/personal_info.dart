import 'package:flutter/material.dart';
import '../components/bottom_nav.dart';
import 'app_shell.dart';
import 'allergies.dart';
import 'profile_page.dart';
import 'role_page.dart';
import 'phone_page.dart';

/// ------------------------------
/// Mock API models & service
/// ------------------------------
class PersonalInfoData {
  final String userId;
  final String firstName;
  final String lastName;
  final String username;
  final String avatarUrl;

  const PersonalInfoData({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.avatarUrl,
  });
}

class PersonalInfoApi {
  static const _mockUserId = 'U1234567';
  static const _mockFirstName = 'Dekyingtumtim';
  static const _mockLastName = 'NaUniCom';
  static const _mockUsername = 'tumtim';
  static const _mockAvatar =
      'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=800&auto=format&fit=crop';

  static Future<PersonalInfoData> fetchPersonalInfo({String? userId}) async {
    await Future.delayed(const Duration(milliseconds: 800));
    return const PersonalInfoData(
      userId: _mockUserId,
      firstName: _mockFirstName,
      lastName: _mockLastName,
      username: _mockUsername,
      avatarUrl: _mockAvatar,
    );
  }
}

class PersonalInfoPage extends StatefulWidget {
  final String? userId;

  const PersonalInfoPage({super.key, this.userId});

  static const _brandGreen = Color(0xFF556B2F);
  static const _mintBg = Color(0xFFE6F0E6);

  @override
  State<PersonalInfoPage> createState() => _PersonalInfoPageState();
}

class _PersonalInfoPageState extends State<PersonalInfoPage> {
  late Future<PersonalInfoData> _future;

  @override
  void initState() {
    super.initState();
    _future = PersonalInfoApi.fetchPersonalInfo(userId: widget.userId);
  }

  void _onDockTap(BuildContext context, int i) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => AppShell(initialIndex: i)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: PersonalInfoPage._brandGreen),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const ProfilePage()),
            );
          },
        ),
        title: const Text(
          'Personal Information',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ),
      body: FutureBuilder<PersonalInfoData>(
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
                    onPressed: () {
                      setState(() {
                        _future = PersonalInfoApi.fetchPersonalInfo(userId: widget.userId);
                      });
                    },
                    child: const Text('ลองอีกครั้ง'),
                  ),
                ],
              ),
            );
          }

          final data = snapshot.data!;

          return SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Color(0xFF5AA7FF), width: 2),
                  ),
                  child: CircleAvatar(
                    radius: 50,
                    backgroundImage: NetworkImage(data.avatarUrl),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    data.firstName + ' ' + data.lastName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${data.username}@ku.th',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: PersonalInfoPage._mintBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      _InfoTile(icon: Icons.badge_outlined, title: 'User id: ${data.userId}'),
                      const Divider(height: 0),
                      _InfoTile(icon: Icons.person_outline, title: 'First name: ${data.firstName}'),
                      const Divider(height: 0),
                      _InfoTile(icon: Icons.person_2_outlined, title: 'Last name: ${data.lastName}'),
                      const Divider(height: 0),
                      _InfoTile(
                        icon: Icons.phone_rounded,
                        title: 'Phone: +66 88-888-8888',
                        chevron: true,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const PhonePage()),
                          );
                        },
                      ),
                      const Divider(height: 0),
                      _InfoTile(
                        icon: Icons.info_outline,
                        title: 'Allergies',
                        chevron: true,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const AllergiesPage()),
                          );
                        },
                      ),
                      const Divider(height: 0),
                      _InfoTile(
                        icon: Icons.group_outlined,
                        title: 'Roles',
                        chevron: true,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const RolePage()),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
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

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool chevron;
  final VoidCallback? onTap;

  const _InfoTile({
    required this.icon,
    required this.title,
    this.chevron = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: PersonalInfoPage._brandGreen),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: Colors.black,
        ),
      ),
      trailing: chevron ? const Icon(Icons.arrow_forward_ios, size: 16) : null,
      onTap: onTap,
    );
  }
}