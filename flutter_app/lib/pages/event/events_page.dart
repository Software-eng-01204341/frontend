// lib/pages/event/events_page.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../components/app_colors.dart';
import '../../models/event.dart';

import '../../components/filter_pill.dart';
import '../../components/filter_sheet.dart';
import '../profile/profile_page.dart';
import 'event_details_page.dart';
import 'request_page.dart';

class EventsPage extends StatefulWidget {
  const EventsPage({super.key});
  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  late final Future<List<_EventVM>> _future;

  final _searchCtrl = TextEditingController();
  int _activeFiltersCount = 0;
  FilterSheetResult _filters = const FilterSheetResult();
  int _pendingRequests = 1; // mock: ใส่จำนวนจริงจาก API ได้

  @override
  void initState() {
    super.initState();
    _future = _MockEventApi().fetchEvents();
    _loadPendingRequests();
  }

  Future<void> _loadPendingRequests() async {
    // TODO: เปลี่ยนเป็นเรียก API จริง เช่น GET /events/{id}/requests?status=pending&countOnly=true
    // final count = await RequestApi().fetchPendingCount(eventId);
    // setState(() => _pendingRequests = count);
    setState(() => _pendingRequests = 1); // mock ตามภาพ
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onAvatarTap() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfilePage()));
  }

  Future<void> _openFilterSheet() async {
    final result = await showModalBottomSheet<FilterSheetResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const FilterBottomSheet(
        loadFilters: mockLoadFilters,
        initial: FilterSheetResult(facultyIds: {}, clubIds: {}, categoryIds: {}),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _filters = result;
      _activeFiltersCount = result.facultyIds.length +
          result.departmentIds.length +
          result.clubIds.length +
          result.categoryIds.length +
          result.rolesIds.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Column(
          children: [
            // ===== Header =====
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: _onAvatarTap,
                          child: const CircleAvatar(
                            radius: 20,
                            backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=3'),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              'Event Calendar',
                              style: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.sage,
                                height: 1,
                                letterSpacing: .2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        Image.asset('assets/images/KU.png', height: 45, fit: BoxFit.contain),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE6E6E6)),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              children: [
                                const Icon(Icons.search, size: 20, color: Colors.black45),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _searchCtrl,
                                    textInputAction: TextInputAction.search,
                                    decoration: const InputDecoration(
                                      hintText: 'Search events',
                                      border: InputBorder.none,
                                      isCollapsed: true,
                                    ),
                                    onSubmitted: (_) => setState(() {}),
                                  ),
                                ),
                                if (_searchCtrl.text.isNotEmpty)
                                  GestureDetector(
                                    onTap: () {
                                      _searchCtrl.clear();
                                      setState(() {});
                                    },
                                    child: const Icon(Icons.close_rounded,
                                        size: 18, color: Colors.black38),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilterPill(
                          label: 'filter',
                          leading: Icons.filter_list,
                          selected: _activeFiltersCount > 0,
                          onTap: _openFilterSheet,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            // ===== Content =====
            Expanded(
              child: FutureBuilder<List<_EventVM>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Failed to load: ${snap.error}'),
                      ),
                    );
                  }

                  var items = snap.data ?? const <_EventVM>[];

                  final q = _searchCtrl.text.trim().toLowerCase();
                  if (q.isNotEmpty) {
                    items = items
                        .where((vm) =>
                            vm.event.title.toLowerCase().contains(q) ||
                            (vm.event.location ?? '').toLowerCase().contains(q))
                        .toList();
                  }
                  if (items.isEmpty) return const Center(child: Text('No events'));

                  // sort by start time ascending (nearest first)
                  items.sort((a, b) => a.event.startTime.compareTo(b.event.startTime));

                  // build list: Year -> Month -> Card
                  final display = <_DisplayItem>[];
                  int? lastYear;
                  int? lastMonth;
                  for (final vm in items) {
                    final y = vm.event.startTime.year;
                    final m = vm.event.startTime.month;
                    if (lastYear != y) {
                      display.add(_DisplayItem.year(y));
                      lastYear = y;
                      lastMonth = null;
                    }
                    if (lastMonth != m) {
                      display.add(_DisplayItem.month(m));
                      lastMonth = m;
                    }
                    display.add(_DisplayItem.card(vm));
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                    itemCount: display.length,
                    itemBuilder: (context, i) {
                      final it = display[i];
                      if (it.year != null) return _YearHeader(year: it.year!);
                      if (it.month != null) return _MonthHeader(month: it.month!);
                      return _EventCard(vm: it.vm!);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),

      // ===== Floating Request Button =====
      floatingActionButton: _RequestFab(
        count: _pendingRequests,
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const RequestPage()),
          );
          // กลับมาแล้วรีเฟรช badge
          if (mounted) _loadPendingRequests();
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

class _DisplayItem {
  final int? year;
  final int? month;
  final _EventVM? vm;
  _DisplayItem.year(this.year)
      : month = null,
        vm = null;
  _DisplayItem.month(this.month)
      : year = null,
        vm = null;
  _DisplayItem.card(this.vm)
      : year = null,
        month = null;
}

/// Headers
class _YearHeader extends StatelessWidget {
  final int year;
  const _YearHeader({required this.year});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          '$year',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
        ),
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  final int month;
  const _MonthHeader({required this.month});

  @override
  Widget build(BuildContext context) {
    final label = _monthShortEn(month).toUpperCase();

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 8, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Transform.translate(
          offset: const Offset(-12, 0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(14),
                bottomRight: Radius.circular(14),
                topLeft: Radius.circular(0),
                bottomLeft: Radius.circular(0),
              ),
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 16,
                    color: AppColors.deepGreen,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .4,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ViewModel
class _EventVM {
  final AppEvent event;
  final int joined;
  final int capacity;
  final List<EventDayDetail> dayDetails; // non-null

  const _EventVM(
    this.event, {
    this.joined = 0,
    this.capacity = 0,
    this.dayDetails = const [], // ✅ default เป็น [] เสมอ
  });
}

/// Card (dynamic) — left date column, image, details (no time line)
class _EventCard extends StatelessWidget {
  final _EventVM vm;
  const _EventCard({required this.vm});

  static const double _imageWidth = 76;

  @override
  Widget build(BuildContext context) {
    final e = vm.event;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(
            builder: (_) => EventDetailPage.fromListItem(
              event: vm.event,
              dayDetails: vm.dayDetails, // ส่งเป็นลิสต์ (non-null)
            ),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ===== Left: Date column (DAY + WEEKDAY) =====
                SizedBox(
                  width: 46,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${e.startTime.day}',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: Colors.black87,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _weekdayShortEn(e.startTime.weekday).toUpperCase(),
                        style: textTheme.labelLarge?.copyWith(
                          color: Colors.black54,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // ===== Image (fills card height) =====
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: _imageWidth,
                    child: (e.imageUrl == null || e.imageUrl!.isEmpty)
                        ? Container(color: const Color(0xFFEFEFEF))
                        : SizedBox.expand(
                            child: Image.network(
                              e.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  Container(color: const Color(0xFFEFEFEF)),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),

                // ===== Details (title, date range text, location, attendees) =====
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        e.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Date text (English; no time; compact range)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.event_outlined, size: 16, color: AppColors.sage),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _formatDateRangeDateOnlyEn(e.startTime, e.endTime),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(color: Colors.black54),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Location
                      if ((e.location ?? '').isNotEmpty)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.place_outlined, size: 16, color: AppColors.sage),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                e.location!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodyMedium?.copyWith(color: Colors.black54),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 6),

                      // Attendees line (e.g., 0/230)
                      Row(
                        children: [
                          const Icon(Icons.people_outline, size: 16, color: AppColors.sage),
                          const SizedBox(width: 6),
                          Text(
                            '${vm.joined}/${vm.capacity}',
                            style: textTheme.bodyMedium?.copyWith(
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ===== Floating Request FAB =====
class _RequestFab extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _RequestFab({required this.count, required this.onTap});

  static const _btnColor = Color(0xFF5A54EA); // โทนม่วงตามภาพ
  static const _badgeColor = Color(0xFFE94242);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // ปุ่มกลม
          Positioned.fill(
            child: Material(
              color: AppColors.sage ,
              shape: const CircleBorder(),
              elevation: 6,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: const Center(
                  child: Icon(Icons.person_add_alt_1, color: Colors.white, size: 28),
                ),
              ),
            ),
          ),
          // Badge มุมขวาบน
          if (count > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: const BoxDecoration(
                  color: _badgeColor,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                child: Center(
                  child: Text(
                    count > 9 ? '9+' : '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// ===== Mock API =====
class _MockEventApi {
  Future<List<_EventVM>> fetchEvents() async {
    await Future.delayed(const Duration(milliseconds: 700));
    final now = DateTime.now();

    // หลายเดือนภายในปีเดียว + มีหลายปี
    final data = <Map<String, dynamic>>[
      // ปีนี้: Oct (single-day)
      {
        'id': 'e1',
        'title': 'KU Tech Talk: Flutter for Campus Apps',
        'description': 'Workshop about UI/UX and architecture for campus systems',
        'category': 'Academic',
        'role': 'student',
        'location': 'CPSK 3rd Floor, Room 301',
        'startTime': DateTime(now.year, 10, 3, 12).toIso8601String(),
        'endTime': DateTime(now.year, 10, 3, 14).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/flutter-campus/960/540',
        'organizer': 'CPSK Club',
        'isFree': true,
        'likeCount': 42,
        'commentCount': 9,
        'joined': 0,
        'capacity': 230,
      },

      // ปีนี้: Oct (multi-day)
      {
        'id': 'e2',
        'title': 'Career Day: Tech & Startups',
        'description': 'Meet tech companies and resume workshop',
        'category': 'Career',
        'role': 'student',
        'location': 'Exhibition Hall',
        'startTime': DateTime(now.year, 10, 10, 10).toIso8601String(),
        'endTime': DateTime(now.year, 10, 12, 16).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/career-day/960/540',
        'organizer': 'KU Career Center',
        'isFree': true,
        'likeCount': 67,
        'commentCount': 12,
        'joined': 45,
        'capacity': 150,

        'days': [
          {
            'id': 'e2-d1',
            'date': DateTime(now.year, 10, 10).toIso8601String(),
            'startTime': DateTime(now.year, 10, 10, 10, 00).toIso8601String(),
            'endTime': DateTime(now.year, 10, 10, 16, 30).toIso8601String(),
            'location': 'Exhibition Hall — Zone A',
            'title': 'Company Booths & CV Clinic',
            'description': 'บูธบริษัทสายเทค + มุมตรวจเรซูเม่โดย HR',
            'notes': 'เตรียมเรซูเม่เป็น PDF/Print มาด้วย',
            'mapUrl': 'https://example.com/maps/expo-a',
            'isFree': true,
          },
          {
            'id': 'e2-d2',
            'date': DateTime(now.year, 10, 11).toIso8601String(),
            'startTime': DateTime(now.year, 10, 11, 10, 00).toIso8601String(),
            'endTime': DateTime(now.year, 10, 11, 17, 00).toIso8601String(),
            'location': 'Exhibition Hall — Theater',
            'title': 'Panel: How to Break into Startups',
            'description': 'พาเนลผู้ก่อตั้ง/วิศวกรจากสตาร์ทอัพ แชร์เส้นทางอาชีพ',
            'notes': 'เตรียมคำถามสำหรับ Q&A ตอนท้าย',
            'mapUrl': 'https://example.com/maps/expo-theater',
            'isFree': true,
          },
          {
            'id': 'e2-d3',
            'date': DateTime(now.year, 10, 12).toIso8601String(),
            'startTime': DateTime(now.year, 10, 12, 13, 00).toIso8601String(),
            'endTime': DateTime(now.year, 10, 12, 16, 00).toIso8601String(),
            'location': 'Career Center Lab',
            'title': 'Mock Interview & Portfolio Review',
            'description': 'จำลองสัมภาษณ์ + รีวิวพอร์ตโฟลิโอแบบตัวต่อตัว',
            'notes': 'ลงทะเบียนรอบหน้างาน จำกัดที่นั่ง',
            'mapUrl': 'https://example.com/maps/career-lab',
            'isFree': true,
          },
        ],
      },

      // ปีนี้: Nov (single-day)
      {
        'id': 'e3',
        'title': 'Freshy Night ${now.year}',
        'description': 'Concert and activities for newcomers',
        'category': 'Social',
        'role': 'student',
        'location': 'Intharajantrasatit Stadium',
        'startTime': DateTime(now.year, 11, 6, 18).toIso8601String(),
        'endTime': DateTime(now.year, 11, 6, 22).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/freshy-night/960/540',
        'organizer': 'KU Student Union',
        'isFree': false,
        'likeCount': 128,
        'commentCount': 34,
        'joined': 120,
        'capacity': 400,
      },

      // ปีนี้: Dec (multi-day)
      {
        'id': 'e4',
        'title': 'Winter Market',
        'description': 'Local foods, crafts, and music',
        'category': 'Social',
        'role': 'student',
        'location': 'Main Lawn',
        'startTime': DateTime(now.year, 12, 20, 15).toIso8601String(),
        'endTime': DateTime(now.year, 12, 22, 21).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/winter-market/960/540',
        'organizer': 'KU Volunteers',
        'isFree': true,
        'likeCount': 23,
        'commentCount': 5,
        'joined': 60,
        'capacity': 250,

        'days': [
          {
            'id': 'e4-d1',
            'date': DateTime(now.year, 12, 20).toIso8601String(),
            'startTime': DateTime(now.year, 12, 20, 15, 00).toIso8601String(),
            'endTime': DateTime(now.year, 12, 20, 20, 30).toIso8601String(),
            'location': 'Main Lawn — Zone A',
            'title': 'Opening Day & Food Trucks',
            'description': 'พิธีเปิด 15:30 น. + ขบวน Food Trucks และดนตรีสด',
            'notes': 'นำกระบอกน้ำส่วนตัว • จุดคัดแยกขยะใกล้ทางเข้า',
            'mapUrl': 'https://example.com/maps/main-lawn-a',
            'isFree': true,
          },
          {
            'id': 'e4-d2',
            'date': DateTime(now.year, 12, 21).toIso8601String(),
            'startTime': DateTime(now.year, 12, 21, 12, 00).toIso8601String(),
            'endTime': DateTime(now.year, 12, 21, 21, 00).toIso8601String(),
            'location': 'Main Lawn — Zone B (Crafts)',
            'title': 'Handmade & Workshop Day',
            'description': 'โซนงานคราฟต์ + Workshop ทำเทียนหอม/สลักไม้',
            'notes': 'รับหน้างาน จำกัด 20 ที่ต่อรอบ',
            'mapUrl': 'https://example.com/maps/main-lawn-b',
            'isFree': true,
          },
          {
            'id': 'e4-d3',
            'date': DateTime(now.year, 12, 22).toIso8601String(),
            'startTime': DateTime(now.year, 12, 22, 16, 00).toIso8601String(),
            'endTime': DateTime(now.year, 12, 22, 21, 00).toIso8601String(),
            'location': 'Auditorium & Main Lawn — Stage',
            'title': 'Closing Concert & Charity',
            'description': 'คอนเสิร์ตปิดงาน 19:00 น. + โซนการกุศล',
            'notes': 'แนะนำมาถึงก่อนเวลา 30 นาที',
            'mapUrl': 'https://example.com/maps/auditorium',
            'isFree': true,
          },
        ],
      },

      // ปีหน้า: Jan (multi-day)
      {
        'id': 'e5',
        'title': 'Open House ${now.year + 1}',
        'description': 'Campus tour and demo classes',
        'category': 'Campus',
        'role': 'guest',
        'location': 'KU Main Gate',
        'startTime': DateTime(now.year + 1, 1, 12, 9).toIso8601String(),
        'endTime': DateTime(now.year + 1, 1, 15, 15).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/openhouse/960/540',
        'organizer': 'KU PR',
        'isFree': true,
        'likeCount': 5,
        'commentCount': 1,
        'joined': 10,
        'capacity': 100,

        'days': [
          {
            'id': 'e5-d1',
            'date': DateTime(now.year + 1, 1, 12).toIso8601String(),
            'startTime': DateTime(now.year + 1, 1, 12, 9, 00).toIso8601String(),
            'endTime': DateTime(now.year + 1, 1, 12, 15, 00).toIso8601String(),
            'location': 'Main Gate → Faculty Loop',
            'title': 'Campus Tour (EN)',
            'description': 'ทัวร์ภาษาอังกฤษ แนะนำอาคารหลัก + จุดบริการนิสิต',
            'notes': 'รวมตัว 08:45 ที่ Main Gate',
            'mapUrl': 'https://example.com/maps/campus-route-en',
            'isFree': true,
          },
          {
            'id': 'e5-d2',
            'date': DateTime(now.year + 1, 1, 13).toIso8601String(),
            'startTime': DateTime(now.year + 1, 1, 13, 10, 00).toIso8601String(),
            'endTime': DateTime(now.year + 1, 1, 13, 16, 00).toIso8601String(),
            'location': 'Science Complex — Lab 2',
            'title': 'Demo Classes: Science & Tech',
            'description': 'คาบสาธิตวิชา Data Science / Robotics',
            'notes': 'ลงทะเบียนหน้างานรอบละ 30 ที่นั่ง',
            'mapUrl': 'https://example.com/maps/science-lab2',
            'isFree': true,
          },
          {
            'id': 'e5-d3',
            'date': DateTime(now.year + 1, 1, 14).toIso8601String(),
            'startTime': DateTime(now.year + 1, 1, 14, 9, 30).toIso8601String(),
            'endTime': DateTime(now.year + 1, 1, 14, 15, 30).toIso8601String(),
            'location': 'Auditorium',
            'title': 'Admissions & Scholarships',
            'description': 'บรรยายระบบรับสมัคร ทุนการศึกษา และชีวิตในรั้วมหา’ลัย',
            'notes': 'มีช่วง Q&A พิเศษกับคณาจารย์',
            'mapUrl': 'https://example.com/maps/auditorium',
            'isFree': true,
          },
          {
            'id': 'e5-d4',
            'date': DateTime(now.year + 1, 1, 15).toIso8601String(),
            'startTime': DateTime(now.year + 1, 1, 15, 11, 00).toIso8601String(),
            'endTime': DateTime(now.year + 1, 1, 15, 15, 00).toIso8601String(),
            'location': 'Sports Center',
            'title': 'Clubs & Activities Fair',
            'description': 'ชมรม/กิจกรรม นิสิตปัจจุบันพาเดินบูธ',
            'notes': 'จุดลงทะเบียนสมาชิกชมรมอยู่ทางเข้าซ้ายมือ',
            'mapUrl': 'https://example.com/maps/sports-center',
            'isFree': true,
          },
        ],
      },

      // ปีที่แล้ว: Nov (single-day)
      {
        'id': 'e0',
        'title': 'Alumni Meetup ${now.year - 1}',
        'description': 'Reunion and networking',
        'category': 'Social',
        'role': 'alumni',
        'location': 'Hall B',
        'startTime': DateTime(now.year, 11, 28, 17).toIso8601String(),
        'endTime': DateTime(now.year, 11, 28, 21).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/alumni/960/540',
        'organizer': 'KU Alumni',
        'isFree': true,
        'likeCount': 30,
        'commentCount': 8,
        'joined': 80,
        'capacity': 200,
      },
    ];

    final events = data.map((m) {
      return AppEvent(
        id: m['id'] as String,
        title: m['title'] as String,
        description: m['description'] as String?,
        category: m['category'] as String?,
        role: m['role'] as String?,
        location: m['location'] as String?,
        startTime: DateTime.parse(m['startTime'] as String),
        endTime: (m['endTime'] != null) ? DateTime.parse(m['endTime'] as String) : null,
        imageUrl: m['imageUrl'] as String?,
        organizer: m['organizer'] as String?,
        isFree: m['isFree'] as bool?,
        likeCount: m['likeCount'] as int?,
      );
    }).toList();

    // ✅ Map days -> EventDayDetail แล้วแนบเข้า VM (ไม่มี null)
    return [
      for (final m in data)
        _EventVM(
          events.firstWhere((e) => e.id == m['id']),
          joined: (m['joined'] as num?)?.toInt() ?? 0,
          capacity: (m['capacity'] as num?)?.toInt() ?? 0,
          dayDetails: [
            for (final d in ((m['days'] as List?)?.cast<Map<String, dynamic>>() ?? const []))
              EventDayDetail(
                date: DateTime.parse(d['date']),
                startTime: DateTime.parse(d['startTime']),
                endTime: DateTime.parse(d['endTime']),
                title: d['title'],
                location: d['location'],
                description: d['description'],
                notes: d['notes'],
                mapUrl: d['mapUrl'],
                isFree: d['isFree'],
              ),
          ],
        ),
    ];
  }
}

/// ===== Utilities =====

String _monthShortEn(int m) {
  const names = [
    '',
    'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'
  ];
  return (m >= 1 && m <= 12) ? names[m] : '';
}

String _weekdayShortEn(int weekday) {
  // DateTime.weekday: 1=Mon ... 7=Sun
  const names = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return (weekday >= 1 && weekday <= 7) ? names[weekday] : '';
}

// English date only: single day or compact range "3–4 Oct 2025"
String _formatDateRangeDateOnlyEn(DateTime start, DateTime? end) {
  if (end == null ||
      (start.year == end.year &&
          start.month == end.month &&
          start.day == end.day)) {
    return '${start.day} ${_monthShortEn(start.month)} ${start.year}';
  }
  if (start.year == end.year && start.month == end.month) {
    return '${start.day}–${end.day} ${_monthShortEn(start.month)} ${start.year}';
  }
  if (start.year == end.year) {
    return '${start.day} ${_monthShortEn(start.month)} ${start.year} – '
           '${end.day} ${_monthShortEn(end.month)} ${end.year}';
  }
  return '${start.day} ${_monthShortEn(start.month)} ${start.year} – '
         '${end.day} ${_monthShortEn(end.month)} ${end.year}';
}
