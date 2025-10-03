import 'package:flutter/material.dart';
import '../home_page.dart';
import '../explore/explore_page.dart';
import '../event/events_page.dart';
import '../../components/bottom_nav.dart';
import 'profile_page.dart';

class AllergiesPage extends StatefulWidget {
  const AllergiesPage({super.key});

  @override
  State<AllergiesPage> createState() => _AllergiesPageState();

  static const _brandGreen = Color(0xFF556B2F);
  static const _mintBg = Color(0xFFE6F0E6);
}

class _AllergiesPageState extends State<AllergiesPage> {
  int _selectedIndex = 2;
  late Future<Profile> _profileFuture;
  late Future<Map<String, List<String>>> _allergiesFuture;

  final List<String> _foodAllergies = [];
  final List<String> _healthAllergies = [];

  Future<void> _fetchAllergies() async {
    final data = await ProfileApi.fetchAllergies();
    setState(() {
      _foodAllergies.clear();
      _foodAllergies.addAll(data['food'] ?? []);
      _healthAllergies.clear();
      _healthAllergies.addAll(data['conditions'] ?? []);
    });
  }

  Future<void> _addAllergy({required String category}) async {
    final ctrl = TextEditingController();
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Center(
            child: Container(
              width: MediaQuery.of(ctx).size.width * 0.9,
              margin: const EdgeInsets.symmetric(vertical: 32),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    category == 'food' ? 'Add food allergy' : 'Add health allergy',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      hintText: 'Type here...',
                      filled: true,
                      fillColor: Color(0xFFF6F6F6),
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                      contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    ),
                    onSubmitted: (v) {
                      final t = v.trim();
                      if (t.isNotEmpty) Navigator.pop(ctx, t);
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: () {
                          final t = ctrl.text.trim();
                          if (t.isNotEmpty) Navigator.pop(ctx, t);
                        },
                        child: const Text('Add'),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ),
        );
      },
    );

    if (result != null && result.trim().isNotEmpty) {
      final trimmedResult = result.trim();
      if (category == 'food') {
        await ProfileApi.addFoodAllergy(trimmedResult);
      } else {
        await ProfileApi.addHealthAllergy(trimmedResult);
      }
      await _fetchAllergies();
    }
  }

  @override
  void initState() {
    super.initState();
    _profileFuture = ProfileApi.fetchProfile();
    _allergiesFuture = ProfileApi.fetchAllergies();
    _fetchAllergies();
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;
    setState(() {
      _selectedIndex = index;
    });

    switch(index) {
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
        // Current page: AllergiesPage
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const EventsPage()),
        );
        break;
    }
  }

  void _onDockTap(BuildContext context, int index) {
    if (index == _selectedIndex) return;
    switch(index) {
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
        // Current page: AllergiesPage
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
    return WillPopScope(
      onWillPop: () async {
        await ProfileApi.updateAllergies(
          foods: _foodAllergies,
          conditions: _healthAllergies,
        );
        return true;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () async {
              await ProfileApi.updateAllergies(
                foods: _foodAllergies,
                conditions: _healthAllergies,
              );
              if (!mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const ProfilePage()),
              );
            },
          ),
          title: const Text(
            "Personal Information",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: SingleChildScrollView(
              child: FutureBuilder<Profile>(
                future: _profileFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return const Center(child: Text('Failed to load profile'));
                  } else if (!snapshot.hasData) {
                    return const SizedBox.shrink();
                  }
                  final profile = snapshot.data!;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: AllergiesPage._brandGreen,
                        backgroundImage: profile.avatarBytes != null
                            ? MemoryImage(profile.avatarBytes!)
                            : (profile.avatarUrl.isNotEmpty ? NetworkImage(profile.avatarUrl) : null),
                        child: profile.avatarBytes == null && profile.avatarUrl.isEmpty
                            ? const Icon(Icons.person, color: Colors.white, size: 50)
                            : null,
                      ),
                      const SizedBox(height: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            profile.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 24,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            profile.email,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                      Container(
                        decoration: BoxDecoration(
                          color: AllergiesPage._mintBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Center(
                              child: Text(
                                "Allergies",
                                style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                              minLeadingWidth: 24,
                              horizontalTitleGap: 8,
                              visualDensity: const VisualDensity(horizontal: 0, vertical: -2),
                              leading: const Icon(Icons.lunch_dining, color: Colors.black, size: 24),
                              title: const Text(
                                "Food",
                                style: TextStyle(
                                  fontWeight: FontWeight.w400,
                                  color: Colors.black,
                                  fontSize: 16,
                                ),
                              ),
                              trailing: const Icon(Icons.add, size: 20),
                              onTap: () => _addAllergy(category: 'food'),
                            ),
                            if (_foodAllergies.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Padding(
                                padding: const EdgeInsets.only(left: 8, right: 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: _foodAllergies
                                      .map((e) => Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 4),
                                            child: Row(
                                              children: [
                                                const Icon(Icons.circle, size: 6, color: Colors.black54),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    e,
                                                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ))
                                      .toList(),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            const Divider(height: 0, indent: 16, endIndent: 16),
                            const SizedBox(height: 12),
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                              minLeadingWidth: 24,
                              horizontalTitleGap: 8,
                              visualDensity: const VisualDensity(horizontal: 0, vertical: -2),
                              leading: const Icon(Icons.favorite_border, color: Colors.black, size: 24),
                              title: const Text(
                                "Conditions",
                                style: TextStyle(
                                  fontWeight: FontWeight.w400,
                                  color: Colors.black,
                                  fontSize: 16,
                                ),
                              ),
                              trailing: const Icon(Icons.add, size: 20),
                              onTap: () => _addAllergy(category: 'health'),
                            ),
                            if (_healthAllergies.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Padding(
                                padding: const EdgeInsets.only(left: 8, right: 8, bottom: 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: _healthAllergies
                                      .map((e) => Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 4),
                                            child: Row(
                                              children: [
                                                const Icon(Icons.circle, size: 6, color: Colors.black54),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    e,
                                                    style: const TextStyle(fontSize: 14, color: Colors.black87),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ))
                                      .toList(),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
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
      ),
    );
  }
}