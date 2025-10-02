import 'package:flutter/material.dart';
import '../components/app_colors.dart';
import '../components/bottom_nav.dart';
import 'home_page.dart';
import 'explore/explore_tab_shell.dart';
import 'createpost/add_post_page.dart';
import 'event/events_page.dart';
import 'noti/notifications_page.dart';

class AppShell extends StatefulWidget {
  final int initialIndex;
  const AppShell({super.key, this.initialIndex = 0});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int index;

  // บันทึกว่าหน้าไหนถูกสร้างแล้วบ้าง (เริ่มที่หน้าแรก)
  final _built = <bool>[true, false, false, false, false];

  // Nested navigator for Explore tab
  final GlobalKey<NavigatorState> _exploreNavKey = GlobalKey<NavigatorState>();

  // เก็บ instance ของแต่ละหน้า (สร้างเมื่อถูกใช้งานครั้งแรก)
  final List<Widget?> _pages = [const HomePage(), null, null, null, null];

  Widget _createPage(int i) {
    switch (i) {
      case 1:
        return ExploreTabShell(navKey: _exploreNavKey);
      case 2:
        return const AddPostPage();
      case 3:
        return EventsPage(); // ไม่ใส่ const ถ้าหน้านี้มี state/fetch
      case 4:
        return const NotificationsPage();
      default:
        return const HomePage();
    }
  }

  @override
  void initState() {
    super.initState();
    index = widget.initialIndex;
    _built[index] = true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(
        index: index,
        // ถ้ายังไม่ถูกเลือก ให้ใส่ SizedBox() แทน เพื่อลดการสร้าง/เรียก API
        children: List.generate(5, (i) {
          if (!_built[i]) return const SizedBox.shrink();
          return _pages[i] ??= _createPage(i);
        }),
      ),
      bottomNavigationBar: BottomDockNav(
        index: index,
        onTap: (i) {
          // ถ้ากด Explore
          if (i == 1) {
            if (index == 1) {
              // อยู่แท็บ Explore อยู่แล้ว -> pop กลับหน้า root ของแท็บ
              _exploreNavKey.currentState?.popUntil(
                (r) => r.settings.name == '/explore/root' || r.isFirst,
              );
            } else {
              // สลับไปแท็บ Explore ก่อน แล้วค่อย pop ในเฟรมถัดไป (ให้ Navigator มีตัวตน)
              setState(() {
                index = 1;
                _built[1] = true;
              });
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _exploreNavKey.currentState?.popUntil(
                  (r) => r.settings.name == '/explore/root' || r.isFirst,
                );
              });
            }
            return;
          }

          // กรณีแท็บอื่น ๆ
          setState(() {
            index = i;
            _built[i] = true;
          });
        },
        items: const [
          BottomDockItem(icon: Icons.home_filled, label: 'Home'),
          BottomDockItem(icon: Icons.search_rounded, label: 'Explore'),
          BottomDockItem(icon: Icons.add_box_rounded, label: 'Add'),
          BottomDockItem(icon: Icons.event_rounded, label: 'Events'),
          BottomDockItem(icon: Icons.notifications_rounded, label: 'Notifications'),
        ],
      ),
    );
  }
}
