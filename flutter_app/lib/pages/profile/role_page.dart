import 'package:flutter/material.dart';
import '../home_page.dart';
import '../explore/explore_page.dart';
import '../event/events_page.dart';
import 'club_page.dart';
import 'profile_page.dart';
import '../../components/bottom_nav.dart';

class RolePage extends StatefulWidget {
  const RolePage({super.key});

  static const _brandGreen = Color(0xFF556B2F);
  static const _mintBg = Color(0xFFE6F0E6);

  @override
  State<RolePage> createState() => _RolePageState();
}

/// ------------------------------
/// Mocked API models & service
/// ------------------------------
class UserProfile {
  final String name;
  final String email;
  final String avatarUrl;
  const UserProfile({required this.name, required this.email, required this.avatarUrl});
}

class UserRole {
  final String title;
  final bool navigable; // ถ้าเป็น true จะแสดงลูกศรและกดไปหน้าถัดไปได้
  const UserRole({required this.title, this.navigable = false});
}

class RoleScreenData {
  final UserProfile profile;
  final List<UserRole> roles;
  const RoleScreenData({required this.profile, required this.roles});
}

class RoleApi {
  /// จำลองการเรียก API รวมข้อมูลโปรไฟล์และบทบาทผู้ใช้
  static Future<RoleScreenData> fetchRoleScreenData() async {
    await Future.delayed(const Duration(milliseconds: 900));

    // ข้อมูลตัวอย่างจาก mock API — เปลี่ยนตรงนี้เป็นการยิง endpoint จริงภายหลังได้
    const profile = UserProfile(
      name: 'Dekyingtumtim naunicom',
      email: 'Tumtim@ku.th',
      avatarUrl:
          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=800&auto=format&fit=crop',
    );

    const roles = [
      UserRole(title: 'Student', navigable: false),
      UserRole(title: 'Clubs', navigable: true),
    ];

    return const RoleScreenData(profile: profile, roles: roles);
  }
}

class _RoleTextStyles {
  static const header = TextStyle(
    fontWeight: FontWeight.w700,
    fontSize: 24,
    color: Colors.black87,
  );
  static const name = TextStyle(
    fontWeight: FontWeight.w700,
    fontSize: 24,
    color: Colors.black87,
  );
  static const email = TextStyle(
    fontSize: 16,
    color: Colors.grey,
  );
  static const sectionTitle = TextStyle(
    color: RolePage._brandGreen,
    fontSize: 20,
    fontWeight: FontWeight.w700,
  );
  static const listTitle = TextStyle(
    fontWeight: FontWeight.w400,
    fontSize: 16,
    color: Colors.black,
  );
}

class _RolePageState extends State<RolePage> {
  int _selectedIndex = -1; // not highlighting any tab

  void _onDockTap(BuildContext context, int index) {
    if (index == _selectedIndex) return;
    switch (index) {
      case 0:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomePage()),
        );
        break;
      case 1:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ExplorePage()),
        );
        break;
      case 2:
        // Add page
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const EventsPage()),
        );
        break;
    }
  }

  late final Future<RoleScreenData> _future = RoleApi.fetchRoleScreenData();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: FutureBuilder<RoleScreenData>(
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
                        onPressed: () => setState(() {}),
                        child: const Text('ลองอีกครั้ง'),
                      ),
                    ],
                  ),
                );
              }

              final data = snapshot.data;
              if (data == null) {
                return const Center(child: Text('ไม่พบข้อมูล'));
              }

              final profile = data.profile;
              final roles = data.roles;

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header with back button and title
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.black87),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const ProfilePage()),
                            );
                          },
                        ),
                        const Expanded(
                          child: Center(
                            child: Text('Personal Information', style: _RoleTextStyles.header),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Profile avatar
                    CircleAvatar(
                      radius: 64,
                      backgroundImage: NetworkImage(profile.avatarUrl),
                    ),
                    const SizedBox(height: 16),

                    // Name & email
                    Text(
                      profile.name,
                      textAlign: TextAlign.center,
                      style: _RoleTextStyles.name,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      profile.email,
                      textAlign: TextAlign.center,
                      style: _RoleTextStyles.email,
                    ),

                    const SizedBox(height: 28),

                    // Roles card
                    Container(
                      decoration: BoxDecoration(
                        color: RolePage._mintBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Text('My role', style: _RoleTextStyles.sectionTitle.copyWith(color: Colors.black)),
                          ),
                          const SizedBox(height: 8),
                          ...List.generate(roles.length, (i) {
                            final r = roles[i];
                            return Column(
                              children: [
                                Padding(
                                  padding: EdgeInsets.symmetric(vertical: r.title.toLowerCase() == 'clubs' ? 6 : 8),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                                    minLeadingWidth: 24,
                                    horizontalTitleGap: 10,
                                    leading: Icon(
                                      r.title.toLowerCase() == 'student'
                                          ? Icons.person_outline
                                          : Icons.groups_outlined,
                                      size: 28,
                                      color: Colors.black,
                                    ),
                                    title: Text(r.title, style: _RoleTextStyles.listTitle),
                                    trailing: r.navigable
                                        ? const Icon(Icons.chevron_right, color: Colors.black)
                                        : null,
                                    onTap: () {
                                      if (!r.navigable) return;
                                      if (r.title.toLowerCase() == 'clubs') {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (_) => const ClubPage()),
                                        );
                                      }
                                    },
                                  ),
                                ),
                                if (i != roles.length - 1) const Divider(height: 0),
                              ],
                            );
                          }),
                        ],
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