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
import '../../models/event.dart'; // ใช้ AppEvent
import 'event_details_page.dart'; // ← ไปหน้า detail (มี EventDetailPage + EventDaySchedule)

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

  @override
  void initState() {
    super.initState();
    _future = _MockEventApi().fetchEvents();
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
      // เว้นด้านบน/ขวา/ล่าง ปกติ แต่ด้านซ้ายให้ 0 เพื่อให้ขยับออกได้
      padding: const EdgeInsets.fromLTRB(0, 10, 8, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        // ขยับป้ายออกจากกรอบ ListView เท่ากับ padding ซ้ายของ ListView (12)
        child: Transform.translate(
          offset: const Offset(-12, 0), // <= สำคัญ!
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(14),
                bottomRight: Radius.circular(14),
                topLeft: Radius.circular(0),     // ไม่มีขอบบนฝั่งซ้าย
                bottomLeft: Radius.circular(0),  // ไม่มีขอบล่างฝั่งซ้าย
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
  const _EventVM(this.event, {this.joined = 0, this.capacity = 0});
}

/// Card (dynamic) — left date column, image, details (no time line)
/// การ์ดอีเวนต์ (กดแล้วไปหน้า EventDetailPage)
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
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => EventDetailPage.fromListItem(event: e)),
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
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        // ===== Mock schedules หลายวัน/หลายเวลา (ยืดหยุ่นได้ต่อ event) =====
        // ใส่ตัวอย่างให้ e1: 3 วัน เวลาต่างกัน
        List<EventDaySchedule>? schedules;
        if (e.id == 'e1') {
          final now = DateTime.now();
          final base = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));

          schedules = [
            // Day 1: พรุ่งนี้ 19:00 – 21:00
            EventDaySchedule(
              date: base,
              startTime: DateTime(base.year, base.month, base.day, 19, 00),
              endTime:   DateTime(base.year, base.month, base.day, 21, 00),
            ),
            // Day 2: อีก 2 วันถัดไป 13:30 – 16:15
            EventDaySchedule(
              date: base.add(const Duration(days: 2)),
              startTime: DateTime(base.year, base.month, base.day + 2, 13, 30),
              endTime:   DateTime(base.year, base.month, base.day + 2, 16, 15),
            ),
            // Day 3: อีก 3 วันถัดไป 09:00 – 12:00
            EventDaySchedule(
              date: base.add(const Duration(days: 3)),
              startTime: DateTime(base.year, base.month, base.day + 3, 9, 00),
              endTime:   DateTime(base.year, base.month, base.day + 3, 12, 00),
            ),
          ];
        }
        // ถ้าอยากให้ e2/e3 มีหลายวันด้วย ให้เพิ่มเงื่อนไขแบบเดียวกันนี้ได้

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EventDetailPage.fromListItem(
              event: vm.event,
              commentCount: vm.commentCount, // รองรับพารามิเตอร์นี้
              schedules: schedules,          // ถ้า null จะ fallback เป็นวันเดียวจาก start/end
              showViewMap: false,
              // overrideMode: EventRegMode.requestToJoin, // ถ้าต้องการบังคับโหมดจากตรงนี้
            ),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 0,
        color: AppColors.cardGrey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ซ้าย: รูปโปสเตอร์
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 66,
                  height: 66,
                  child: (e.imageUrl == null || e.imageUrl!.isEmpty)
                      ? Container(color: const Color(0xFFEFEFEF))
                      : Image.network(
                          e.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              Container(color: const Color(0xFFEFEFEF)),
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
              // ขวา: รายละเอียด
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // หมวดหมู่/ฟรี/ผู้จัด
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if ((e.category ?? '').isNotEmpty)
                          _CategoryChip(label: e.category!),
                        if (e.isFree == true)
                          const _PlainChip(
                              icon: Icons.local_offer_outlined, label: 'Free'),
                        if ((e.organizer ?? '').isNotEmpty)
                          _PlainChip(
                              icon: Icons.badge_outlined, label: e.organizer!),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // ชื่ออีเวนต์
                    Text(
                      e.title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepGreen,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),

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
                    // วันเวลา
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.event, size: 18, color: Colors.black54),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _formatDateRange(e.startTime, e.endTime),
                            style: textTheme.bodyMedium?.copyWith(color: Colors.black87),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                    // สถานที่
                    if ((e.location ?? '').isNotEmpty) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.place_outlined, size: 18, color: Colors.black54),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              e.location!,
                              style: textTheme.bodyMedium?.copyWith(color: Colors.black87),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],

                    // ไลก์/คอมเมนต์ + ลูกศร
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          _IconStat(icon: Icons.favorite_border, value: e.likeCount ?? 0),
                          const SizedBox(width: 16),
                          _IconStat(icon: Icons.chat_bubble_outline, value: vm.commentCount),
                          const Spacer(),
                          const Icon(Icons.arrow_forward_ios, size: 16),
                        ],
                      ),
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

class _IconStat extends StatelessWidget {
  final IconData icon;
  final int value;
  const _IconStat({required this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.black54),
        const SizedBox(width: 6),
        Text('$value', style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  const _CategoryChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.chipGrey,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.deepGreen,
            ),
      ),
    );
  }
}

class _PlainChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _PlainChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F2F2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.black87),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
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
      // ปีนี้: Oct
      {
        'id': 'e1',
        'title': 'KU Tech Talk: Flutter for Campus Apps',
        'description': 'Workshop about UI/UX and architecture for campus systems',
        'category': 'Academic',
        'role': 'student',
        'location': 'CPSK 3rd Floor, Room 301',
        'startTime': DateTime(now.year, 10, 3, 12).toIso8601String(),
        'endTime'  : DateTime(now.year, 10, 3, 14).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/flutter-campus/960/540',
        'startTime': now.add(const Duration(days: 1)).toIso8601String(),
        'endTime': now.add(const Duration(days: 1, hours: 2)).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/flutter-campus/960/540',
        'organizer': 'CPSK Club',
        'isFree': true, // ฟรี => registerNow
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
        'endTime'  : DateTime(now.year, 10, 12, 16).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/career-day/960/540',
        'organizer': 'KU Career Center',
        'isFree': true,
        'likeCount': 67,
        'commentCount': 12,
        'joined': 45,
        'capacity': 150,
      },
      // ปีนี้: Nov
      {
        'id': 'e3',
        'title': 'Freshy Night ${now.year}',
        'description': 'Concert and activities for newcomers',
        'category': 'Social',
        'role': 'student',
        'location': 'Intharajantrasatit Stadium',
        'startTime': DateTime(now.year, 11, 6, 18).toIso8601String(),
        'endTime'  : DateTime(now.year, 11, 6, 22).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/freshy-night/960/540',
        'organizer': 'KU Student Union',
        'isFree': false, // ไม่ฟรี => requestToJoin (default)
        'likeCount': 128,
        'commentCount': 34,
        'joined': 120,
        'capacity': 400,
      },
      // ปีนี้: Dec
      {
        'id': 'e4',
        'title': 'Winter Market',
        'description': 'Local foods, crafts, and music',
        'category': 'Social',
        'role': 'student',
        'location': 'Main Lawn',
        'startTime': DateTime(now.year, 12, 20, 15).toIso8601String(),
        'endTime'  : DateTime(now.year, 12, 22, 21).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/winter-market/960/540',
        'organizer': 'KU Volunteers',
        'isFree': true,
        'likeCount': 23,
        'commentCount': 5,
        'joined': 60,
        'capacity': 250,
      },
      // ปีหน้า: Jan
      {
        'id': 'e5',
        'title': 'Open House ${now.year + 1}',
        'description': 'Campus tour and demo classes',
        'category': 'Campus',
        'role': 'guest',
        'location': 'KU Main Gate',
        'startTime': DateTime(now.year + 1, 1, 12, 9).toIso8601String(),
        'endTime'  : DateTime(now.year + 1, 1, 15, 15).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/openhouse/960/540',
        'organizer': 'KU PR',
        'isFree': true,
        'likeCount': 5,
        'commentCount': 1,
        'joined': 10,
        'capacity': 100,
      },
      // ปีที่แล้ว: Nov
      {
        'id': 'e0',
        'title': 'Alumni Meetup ${now.year - 1}',
        'description': 'Reunion and networking',
        'category': 'Social',
        'role': 'alumni',
        'location': 'Hall B',
        'startTime': DateTime(now.year, 11, 28, 17).toIso8601String(),
        'endTime'  : DateTime(now.year, 11, 28, 21).toIso8601String(),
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

    return [
      for (final m in data)
        _EventVM(
          events.firstWhere((e) => e.id == m['id']),
          joined: (m['joined'] as num?)?.toInt() ?? 0,
          capacity: (m['capacity'] as num?)?.toInt() ?? 0,
        ),
      for (final e in events)
        _EventVM(
          e,
          commentCount: (data.firstWhere((m) => m['id'] == e.id)['commentCount'] as int?) ?? 0,
        ),
    ];
  }
}

/// ===== Utilities =====

String _monthShortEn(int m) {
String _formatDateRange(DateTime start, DateTime? end) {
  final sameDay = end != null &&
      start.year == end.year &&
      start.month == end.month &&
      start.day == end.day;

  final dayPart = '${start.day} ${_thaiMonthShort(start.month)} ${start.year}';
  final timeStart = _hhmm(start);

  if (end == null) return '$dayPart เวลา $timeStart';

  if (sameDay) {
    final timeEnd = _hhmm(end);
    return '$dayPart เวลา $timeStart – $timeEnd';
  }

  final dayPartEnd = '${end!.day} ${_thaiMonthShort(end.month)} ${end.year}';
  final timeEnd = _hhmm(end);
  return '$dayPart เวลา $timeStart – $dayPartEnd $timeEnd';
}

String _hhmm(DateTime dt) {
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

/// ฟังก์ชันนี้ถูกเพิ่มเข้ามาเพื่อแก้ error: _thaiMonthShort not defined
String _thaiMonthShort(int m) {
  const names = [
    '',
    'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'
    '',
    'ม.ค.',
    'ก.พ.',
    'มี.ค.',
    'เม.ย.',
    'พ.ค.',
    'มิ.ย.',
    'ก.ค.',
    'ส.ค.',
    'ก.ย.',
    'ต.ค.',
    'พ.ย.',
    'ธ.ค.'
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
