import 'package:flutter/material.dart';
import 'home_page.dart';
import 'explore_page.dart';
import 'events_page.dart';
import 'personal_info.dart';
import 'profile_page.dart';
import '../components/bottom_nav.dart';

class ChangeUsernamePage extends StatefulWidget {
  const ChangeUsernamePage({super.key});

  static const _brandGreen = Color(0xFF556B2F);
  static const _mintBg = Color(0xFFE6F0E6);

  @override
  State<ChangeUsernamePage> createState() => _ChangeUsernamePageState();
}

/// ------------------------------
/// Mock API models & service
/// ------------------------------
class HeaderProfile {
  final String avatarUrl;
  final String name; // display name
  final String email;
  final String username; // current username handle
  const HeaderProfile({
    required this.avatarUrl,
    required this.name,
    required this.email,
    required this.username,
  });
}

class ChangeUsernameApi {
  static String _username = 'dek_tumtim';
  static const String _avatar =
      'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=800&auto=format&fit=crop';
  static const String _name = 'Dekyingtumtim NaUniCom';
  static const String _email = 'tumtim@ku.th';

  static Future<HeaderProfile> fetchHeader() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return HeaderProfile(
      avatarUrl: _avatar,
      name: _name,
      email: _email,
      username: _username,
    );
  }

  /// mock update: validate and then set username
  static Future<bool> updateUsername(String newUsername) async {
    await Future.delayed(const Duration(milliseconds: 700));
    final u = newUsername.trim();
    // very simple validation: 3-20 chars, letters/numbers/underscore only
    final isValid = RegExp(r'^[a-zA-Z0-9_]{3,20}$').hasMatch(u);
    if (!isValid) return false;
    _username = u;
    return true;
  }
}

class _ChangeUsernamePageState extends State<ChangeUsernamePage> {
  final TextEditingController _controller = TextEditingController();
  int _selectedIndex = -1;
  bool _submitting = false;

  late Future<HeaderProfile> _future = ChangeUsernameApi.fetchHeader();

  void _goBackToProfile() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const ProfilePage()),
    );
  }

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
        // Add action if needed
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const EventsPage()),
        );
        break;
    }
  }

  Future<void> _submit() async {
    final input = _controller.text.trim();
    if (input.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a username')),
      );
      return;
    }
    setState(() => _submitting = true);
    final ok = await ChangeUsernameApi.updateUsername(input);
    setState(() => _submitting = false);

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Username updated successfully')),
      );
      setState(() {
        _future = ChangeUsernameApi.fetchHeader();
      });
      _goBackToProfile();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid username. Use 3-20 letters, numbers, or _')),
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
          child: FutureBuilder<HeaderProfile>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError || !snapshot.hasData) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Failed to load profile'),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => setState(() {
                          _future = ChangeUsernameApi.fetchHeader();
                        }),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              final header = snapshot.data!;
              // Pre-fill input with current username (only once)
              if (_controller.text.isEmpty) {
                _controller.text = header.username;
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
                              'setting',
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

                    // Profile header (standardized)
                    CircleAvatar(
                      radius: 50,
                      backgroundImage: NetworkImage(header.avatarUrl),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      header.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      header.email,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Card with input
                    Container(
                      decoration: BoxDecoration(
                        color: ChangeUsernamePage._mintBg,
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
                                'Enter your new username',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Center(
                              child: Text(
                                'Current: @' + header.username,
                                style: const TextStyle(fontSize: 13, color: Colors.black54),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _controller,
                              textAlign: TextAlign.center,
                              decoration: InputDecoration(
                                hintText: 'your username here',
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