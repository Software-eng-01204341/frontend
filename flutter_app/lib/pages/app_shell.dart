import 'package:flutter/material.dart';
import '../components/app_colors.dart';
import '../components/bottom_nav.dart';
import 'home_page.dart';
import 'explore/explore_page.dart';
import 'createpost/add_post_page.dart';
import 'event/events_page.dart';
import 'explore/explore_tab_shell.dart';

class AppShell extends StatefulWidget {
  final int initialIndex;
  const AppShell({super.key, this.initialIndex = 0});

  // 🔑 เผื่ออยากเรียกจากภายนอก
  static final homeNavKey = GlobalKey<NavigatorState>();
  static final exploreNavKey = GlobalKey<NavigatorState>();
  static final eventsNavKey = GlobalKey<NavigatorState>();

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int index;

  // บันทึกว่าหน้าไหนถูกสร้างแล้วบ้าง (เริ่มที่หน้าแรก)
  final _built = <bool>[true, false, false, false];

  // เก็บ instance ของแต่ละหน้า (สร้างเมื่อถูกใช้งานครั้งแรก)
  final List<Widget?> _pages = [null, null, null, null];

  @override
  void initState() {
    super.initState();
    index = widget.initialIndex;
    _built[index] = true;
  }

  // ====== Navigator ต่อแท็บ ======
  Widget _homeTab() {
    return Navigator(
      key: AppShell.homeNavKey,
      onGenerateRoute: (settings) => MaterialPageRoute(
        settings: const RouteSettings(name: '/home/root'),
        builder: (_) => const HomePage(),
      ),
    );
  }

  // Explore ใช้ shell เดิมที่คุณมี พร้อมส่ง key เข้าไป
  Widget _exploreTab() => ExploreTabShell(navKey: AppShell.exploreNavKey);

  // Add เป็นหน้าเดี่ยว ไม่ต้องมี navigator แยก
  Widget _addTab() => const AddPostPage();

  Widget _eventsTab() {
    return Navigator(
      key: AppShell.eventsNavKey,
      onGenerateRoute: (settings) => MaterialPageRoute(
        settings: const RouteSettings(name: '/events/root'),
        builder: (_) => EventsPage(),
      ),
    );
  }

  Widget _createPage(int i) {
    switch (i) {
      case 0:
        return _homeTab();
      case 1:
        return _exploreTab();
      case 2:
        return _addTab();
      case 3:
        return _eventsTab();
      default:
        return _homeTab();
    }
  }

  void _popToRootOfTab(int tabIndex) {
    switch (tabIndex) {
      case 0:
        AppShell.homeNavKey.currentState?.popUntil(
          (r) => r.settings.name == '/home/root' || r.isFirst,
        );
        break;
      case 1:
        AppShell.exploreNavKey.currentState?.popUntil(
          (r) => r.settings.name == '/explore/root' || r.isFirst,
        );
        break;
      case 3:
        AppShell.eventsNavKey.currentState?.popUntil(
          (r) => r.settings.name == '/events/root' || r.isFirst,
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(
        index: index,
        children: List.generate(4, (i) {
          if (!_built[i]) return const SizedBox.shrink();
          return _pages[i] ??= _createPage(i);
        }),
      ),
      bottomNavigationBar: BottomDockNav(
        index: index,
        items: const [
          BottomDockItem(icon: Icons.home_filled, label: 'Home'),
          BottomDockItem(icon: Icons.search_rounded, label: 'Explore'),
          BottomDockItem(icon: Icons.add_box_rounded, label: 'Add'),
          BottomDockItem(icon: Icons.event_rounded, label: 'Events'),
        ],
        onTap: (i) {
          if (i == index) {
            // แตะแท็บเดิม -> pop ถึงหน้ารากของแท็บนั้น
            _popToRootOfTab(i);
            return;
          }
          setState(() {
            index = i;
            _built[i] = true;
          });
          // สลับแท็บแล้ว pop ถึงรากในเฟรมถัดไป (ให้ navigator พร้อมก่อน)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _popToRootOfTab(i);
          });
        },
      ),
    );
  }
}
