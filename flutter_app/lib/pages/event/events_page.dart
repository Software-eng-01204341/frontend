// lib/pages/event/events_page.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../components/app_colors.dart';
import '../../models/event.dart'; // ใช้ AppEvent
import 'event_details_page.dart'; // ← ไปหน้า detail (มี EventDetailPage + EventDaySchedule)

class EventsPage extends StatefulWidget {
  const EventsPage({super.key});

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  late final Future<List<_EventVM>> _future;

  @override
  void initState() {
    super.initState();
    _future = _MockEventApi().fetchEvents();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0.5,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        title: const Text('Event Calendar'),
        centerTitle: true,
      ),
      body: FutureBuilder<List<_EventVM>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('โหลดข้อมูลไม่สำเร็จ: ${snap.error}'),
              ),
            );
          }
          final items = snap.data ?? const <_EventVM>[];
          if (items.isEmpty) {
            return const Center(child: Text('ยังไม่มีอีเวนต์'));
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: items.length,
            itemBuilder: (context, i) => _EventCard(vm: items[i]),
          );
        },
      ),
    );
  }
}

/// ViewModel เสริมเพื่อเก็บจำนวนคอมเมนต์ (โมเดล event.dart ไม่มีฟิลด์นี้)
class _EventVM {
  final AppEvent event;
  final int commentCount;
  const _EventVM(this.event, {this.commentCount = 0});
}

/// การ์ดอีเวนต์ (กดแล้วไปหน้า EventDetailPage)
class _EventCard extends StatelessWidget {
  final _EventVM vm;
  const _EventCard({required this.vm});

  @override
  Widget build(BuildContext context) {
    final e = vm.event;
    final textTheme = Theme.of(context).textTheme;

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
    final data = <Map<String, dynamic>>[
      {
        'id': 'e1',
        'title': 'KU Tech Talk: Flutter for Campus Apps',
        'description':
            'เวิร์กช็อปสั้น ๆ เกี่ยวกับการออกแบบ UI/UX และสถาปัตยกรรมที่ปรับใช้กับระบบมหาวิทยาลัย',
        'category': 'Academic',
        'role': 'student',
        'location': 'CPSK 3rd Floor, Room 301',
        'startTime': now.add(const Duration(days: 1)).toIso8601String(),
        'endTime': now.add(const Duration(days: 1, hours: 2)).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/flutter-campus/960/540',
        'organizer': 'CPSK Club',
        'isFree': true, // ฟรี => registerNow
        'likeCount': 42,
        'commentCount': 9,
      },
      {
        'id': 'e2',
        'title': 'Freshy Night 2025',
        'description': 'คอนเสิร์ตและกิจกรรมสันทนาการสำหรับนิสิตใหม่',
        'category': 'Social',
        'role': 'student',
        'location': 'สนามอินทรีจันทรสถิต',
        'startTime': now.add(const Duration(days: 3, hours: 18)).toIso8601String(),
        'endTime': now.add(const Duration(days: 3, hours: 22)).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/freshy-night/960/540',
        'organizer': 'KU Student Union',
        'isFree': false, // ไม่ฟรี => requestToJoin (default)
        'likeCount': 128,
        'commentCount': 34,
      },
      {
        'id': 'e3',
        'title': 'Career Day: Tech & Startups',
        'description':
            'พบกับบริษัทเทคและสตาร์ทอัพ แนะนำการสมัครงาน/ฝึกงาน พร้อมเวิร์กช็อปเขียนเรซูเม่',
        'category': 'Career',
        'role': 'student',
        'location': 'อาคารนิทรรศการกลาง',
        'startTime': now.add(const Duration(days: 7, hours: 10)).toIso8601String(),
        'endTime': now.add(const Duration(days: 7, hours: 16)).toIso8601String(),
        'imageUrl': 'https://picsum.photos/seed/career-day/960/540',
        'organizer': 'KU Career Center',
        'isFree': true,
        'likeCount': 67,
        'commentCount': 12,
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
      for (final e in events)
        _EventVM(
          e,
          commentCount: (data.firstWhere((m) => m['id'] == e.id)['commentCount'] as int?) ?? 0,
        ),
    ];
  }
}

/// ===== Utilities =====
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
