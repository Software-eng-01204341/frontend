import 'package:flutter/material.dart';
import 'home_page.dart';
import 'explore_page.dart';
import 'events_page.dart';
import 'personal_info.dart';
import 'role_page.dart';
import '../components/bottom_nav.dart';

class ClubPage extends StatefulWidget {
  const ClubPage({super.key});

  static const _brandGreen = Color(0xFF556B2F);
  static const _mintBg = Color(0xFFE6F0E6);

  @override
  State<ClubPage> createState() => _ClubPageState();
}

/// ------------------------------
/// Mock API models & service
/// ------------------------------
class ClubHeaderProfile {
  final String avatarUrl;
  final String name;
  final String email;
  const ClubHeaderProfile({
    required this.avatarUrl,
    required this.name,
    required this.email,
  });
}

class ClubItemData {
  final String role;    // เช่น 'สมาชิกชมรม'
  final String clubName; // เช่น 'สโมสรนิสิตคณะวิศวกรรมศาสตร์'
  const ClubItemData({required this.role, required this.clubName});
}

class ClubScreenData {
  final ClubHeaderProfile profile;
  final List<ClubItemData> clubs;
  const ClubScreenData({required this.profile, required this.clubs});
}

class ClubApi {
  static Future<ClubScreenData> fetchClubScreenData() async {
    await Future.delayed(const Duration(milliseconds: 700));

    const profile = ClubHeaderProfile(
      avatarUrl:
          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=800&auto=format&fit=crop',
      name: 'Dekyingtumtim naunicom',
      email: 'Tumtim@ku.th',
    );

    const clubs = [
      ClubItemData(role: 'สมาชิกชมรม', clubName: 'สโมสรนิสิตคณะวิศวกรรมศาสตร์'),
      ClubItemData(role: 'รองหัวหน้าชมรม', clubName: 'cpskclub'),
      ClubItemData(role: 'หัวหน้าชมรม', clubName: 'ชมรมรักษ์ช้างไทย'),
    ];

    return const ClubScreenData(profile: profile, clubs: clubs);
  }
}

class _ClubPageState extends State<ClubPage> {
  int _selectedIndex = -1; // not highlighting any tab
  late final Future<ClubScreenData> _future = ClubApi.fetchClubScreenData();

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
        // Add page (if any)
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const EventsPage()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: FutureBuilder<ClubScreenData>(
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

              final data = snapshot.data!;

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
                              MaterialPageRoute(builder: (_) => const RolePage()),
                            );
                          },
                        ),
                        const Expanded(
                          child: Center(
                            child: Text(
                              'Personal Information',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 24,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Profile avatar (standardized)
                    CircleAvatar(
                      radius: 50,
                      backgroundImage: NetworkImage(data.profile.avatarUrl),
                    ),
                    const SizedBox(height: 12),

                    // Name & email (standardized)
                    Text(
                      data.profile.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      data.profile.email,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Clubs card (from API)
                    Container(
                      decoration: BoxDecoration(
                        color: ClubPage._mintBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(
                            child: Text(
                              'MY CLUBS',
                              style: TextStyle(
                                color: ClubPage._brandGreen,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          ...ListTile.divideTiles(
                            context: context,
                            tiles: data.clubs.map((c) => _ClubItem(
                                  role: c.role,
                                  clubName: c.clubName,
                                )),
                          ).toList(),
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

class _ClubItem extends StatelessWidget {
  const _ClubItem({
    required this.role,
    required this.clubName,
  });

  final String role;
  final String clubName;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      minLeadingWidth: 24,
      horizontalTitleGap: 12,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            role,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            clubName,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}