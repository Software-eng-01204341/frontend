import 'package:flutter/material.dart';
import 'package:flutter_app/pages/home_page.dart';
import 'package:flutter_app/pages/explore_page.dart';
import 'package:flutter_app/pages/events_page.dart';
import 'package:flutter_app/pages/personal_info.dart';
import 'package:flutter_app/pages/role_page.dart';
import 'package:flutter_app/pages/allergies.dart';
import '../components/bottom_nav.dart';

// ---- Mock API for profile header ----
class HeaderProfile {
  final String avatarUrl;
  final String name;
  final String email;
  const HeaderProfile({required this.avatarUrl, required this.name, required this.email});
}

class HeaderProfileApi {
  static const _avatar = 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=800&auto=format&fit=crop';
  static const _name = 'Dekyingtumtim NaUniCom';
  static const _email = 'tumtim@ku.th';

  static Future<HeaderProfile> fetchHeaderProfile() async {
    await Future.delayed(const Duration(milliseconds: 600));
    return const HeaderProfile(avatarUrl: _avatar, name: _name, email: _email);
  }
}

class HealthAllergiesPage extends StatefulWidget {
  const HealthAllergiesPage({super.key});

  @override
  State<HealthAllergiesPage> createState() => _HealthAllergiesPageState();
}

class _HealthAllergiesPageState extends State<HealthAllergiesPage> {
  static const Color _brandGreen = Color(0xFF556B2F);
  static const Color _mintBg = Color(0xFFE6F0E6);

  final TextEditingController _controller = TextEditingController();
  final List<String> _allergies = [];

  late Future<HeaderProfile> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = HeaderProfileApi.fetchHeaderProfile();
  }

  void _onDockTap(int index) {
    switch (index) {
      case 0:
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const HomePage()));
        break;
      case 1:
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const ExplorePage()));
        break;
      case 2:
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const EventsPage()));
        break;
      case 3:
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const PersonalInfoPage()));
        break;
      default:
        // do nothing or handle unknown index
        break;
    }
  }

  void _addAllergy() {
    final text = _controller.text.trim();
    if (text.isNotEmpty) {
      setState(() {
        _allergies.add(text);
        _controller.clear();
      });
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
      bottomNavigationBar: BottomDockNav(
        index: -1,
        onTap: _onDockTap,
        items: const [
          BottomDockItem(icon: Icons.home_filled, label: 'Home'),
          BottomDockItem(icon: Icons.search_rounded, label: 'Explore'),
          BottomDockItem(icon: Icons.add_rounded, label: 'Add'),
          BottomDockItem(icon: Icons.event_rounded, label: 'Events'),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const AllergiesPage()),
                      );
                    },
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Personal Information',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48), // to balance the back button space
                ],
              ),
              const SizedBox(height: 12),
              FutureBuilder<HeaderProfile>(
                future: _profileFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: CircularProgressIndicator(),
                    );
                  }
                  if (snapshot.hasError || !snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Failed to load profile'),
                    );
                  }
                  final p = snapshot.data!;
                  return Column(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundImage: NetworkImage(p.avatarUrl),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p.email,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                 color: _mintBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Center(
                      child: Text(
                        'Health allergies',
                        style: const TextStyle(
                          // color: Colors.black87,
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ).copyWith(color: _brandGreen),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        hintText: 'Enter Health allergies',
                        border: OutlineInputBorder(),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _addAllergy,
                      child: const Text('Add'),
                    ),
                    const SizedBox(height: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _allergies
                          .map((allergy) => _AllergyItem(allergyName: allergy))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AllergyItem extends StatelessWidget {
  final String allergyName;
  const _AllergyItem({required this.allergyName});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text(
        allergyName,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
      ),
    );
  }
}