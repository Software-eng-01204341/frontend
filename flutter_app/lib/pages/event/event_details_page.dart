// lib/pages/event/event_detail_page.dart
import 'package:flutter/material.dart';
import '../../models/event.dart';

// ===== THEME =====
const _bg = Color(0xFFFFFFFF);
const _cardRadius = 26.0;
const _sheetRadius = 26.0;

// เขียวหลัก (ปกติ)
const _accent = Color(0xFF7FAA3B);
const _accentDark = Color(0xFF6C8F31);

// 🔴 สีแดงตอน Cancel Request
const _danger = Color(0xFFE53935);
const _dangerDark = Color(0xFFC62828);

const _textPrimary = Colors.black87;
const _textSecondary = Colors.black54;

const _titleSize = 24.0;
const _bodySize = 16.0;

// ===== Registration modes/status =====
enum EventRegMode { registerNow, requestToJoin }
enum EventRegStatus { notJoined, awaitingConfirmation, joined }

/// วัน/รอบจัดงาน
class EventDaySchedule {
  final DateTime date;
  final DateTime startTime;
  final DateTime endTime;
  EventDaySchedule({
    required this.date,
    required this.startTime,
    required this.endTime,
  });
}

class EventDetailPage extends StatefulWidget {
  const EventDetailPage.fromListItem({
    super.key,
    required this.event,
    this.commentCount = 0,
    this.overrideMode,
    this.schedules,
    this.showViewMap = false,
  });

  final AppEvent event;
  final int commentCount;
  final EventRegMode? overrideMode;
  final List<EventDaySchedule>? schedules;
  final bool showViewMap;

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  late final EventRegMode _mode = widget.overrideMode ??
      ((widget.event.isFree ?? false)
          ? EventRegMode.registerNow
          : EventRegMode.requestToJoin);

  EventRegStatus _status = EventRegStatus.notJoined;
  bool _submitting = false;

  late final List<EventDaySchedule> _schedules = widget.schedules ??
      [
        EventDaySchedule(
          date: DateTime(
            widget.event.startTime.year,
            widget.event.startTime.month,
            widget.event.startTime.day,
          ),
          startTime: widget.event.startTime,
          endTime: widget.event.endTime ??
              widget.event.startTime.add(const Duration(hours: 1)),
        )
      ];

  int _selected = 0;
  final _tabScroll = ScrollController();

  // ===== Labels =====
  String _primaryLabel() {
    switch (_mode) {
      case EventRegMode.registerNow:
        return _status == EventRegStatus.joined ? "YOU'RE IN" : "REGISTER NOW";
      case EventRegMode.requestToJoin:
        if (_status == EventRegStatus.joined) return "YOU'RE IN";
        if (_status == EventRegStatus.awaitingConfirmation) return "CANCEL REQUEST";
        return "REQUEST TO JOIN";
    }
  }

  // ===== Dynamic colors =====
  Color _primaryBgColor() {
    // รอการอนุมัติ → แสดง “CANCEL REQUEST” และใช้สีแดง
    if (_mode == EventRegMode.requestToJoin &&
        _status == EventRegStatus.awaitingConfirmation) {
      return _danger;
    }
    return _accent;
  }

  Color _primaryOverlayColor() {
    if (_mode == EventRegMode.requestToJoin &&
        _status == EventRegStatus.awaitingConfirmation) {
      return _dangerDark.withOpacity(.12);
    }
    return _accentDark.withOpacity(.12);
  }

  // ===== Enabled/Disabled =====
  bool _isPrimaryDisabled() {
    if (_submitting) return true;
    if (_status == EventRegStatus.joined) return true; // เข้าร่วมแล้ว ปิดปุ่ม
    return false; // อื่น ๆ กดได้ รวมถึงยกเลิกคำขอ
  }

  // ===== Action =====
  Future<void> _onPrimaryTap() async {
    if (_isPrimaryDisabled()) return;
    setState(() => _submitting = true);

    await Future.delayed(const Duration(milliseconds: 250));

    String toast;
    if (_mode == EventRegMode.registerNow) {
      _status = EventRegStatus.joined;
      toast = "You're in!";
    } else {
      if (_status == EventRegStatus.awaitingConfirmation) {
        // ยกเลิกคำขอ
        _status = EventRegStatus.notJoined;
        toast = "Request canceled";
      } else {
        // ส่งคำขอ
        _status = EventRegStatus.awaitingConfirmation;
        toast = "Request sent";
      }
    }

    setState(() => _submitting = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(toast)));
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    final current = _schedules[_selected];

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Event  Details',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700),
        ),
      ),

      // ปุ่มล่าง (สีเปลี่ยนตามสถานะ)
      bottomNavigationBar: _bottomPrimaryButton(),

      body: LayoutBuilder(
        builder: (context, constraints) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Container(
                width: 900,
                height: constraints.maxHeight - 20,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_cardRadius),
                  color: Colors.black,
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _heroHeaderWithImage(e),

                    Expanded(
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(_sheetRadius),
                            topRight: Radius.circular(_sheetRadius),
                          ),
                        ),
                        child: Scrollbar(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _dateTabsBar(),
                                const SizedBox(height: 8),
                                _timeRow(current.startTime, current.endTime),
                                const SizedBox(height: 14),
                                _titleBlock(e.title),
                                const SizedBox(height: 10),
                                _locationRow(e.location),
                                const SizedBox(height: 10),
                                _organizerRow(e.organizer),
                                const SizedBox(height: 18),
                                _descriptionSection(e.description),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ===== HERO (Image + Q&A pill เขียว) =====
  Widget _heroHeaderWithImage(AppEvent e) {
    return Stack(
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: (e.imageUrl == null || e.imageUrl!.isEmpty)
              ? Container(
                  color: const Color(0xFF1D242A),
                  child: const Center(
                    child: Icon(Icons.image_not_supported_outlined, color: Colors.white60, size: 42),
                  ),
                )
              : Image.network(
                  e.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFF1D242A),
                    child: const Center(
                      child: Icon(Icons.image_not_supported_outlined, color: Colors.white60, size: 42),
                    ),
                  ),
                ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: Material(
            color: _accent,
            elevation: 3,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Open Q&A…')),
                );
              },
              borderRadius: BorderRadius.circular(14),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Text(
                  'Q&A',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===== ปุ่มหลักด้านล่าง (สีเปลี่ยนตามสถานะ) =====
  Widget _bottomPrimaryButton() {
    final bg = _primaryBgColor();
    final overlay = _primaryOverlayColor();

    return SafeArea(
      top: false,
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 20),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isPrimaryDisabled() ? null : _onPrimaryTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: bg,
              foregroundColor: Colors.white,
              elevation: 4,
              shadowColor: Colors.black26,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ).copyWith(
              overlayColor: WidgetStatePropertyAll(overlay),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_submitting) ...[
                  const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                ],
                Text(
                  _primaryLabel(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    letterSpacing: .4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===== Tabs วันที่แบบแนวนอน (แท็บที่เลือกเป็นสีเขียว) =====
  Widget _dateTabsBar() {
    return Row(
      children: [
        _arrowBtn(icon: Icons.chevron_left_rounded, onTap: () {
          _tabScroll.animateTo(
            (_tabScroll.offset - 220).clamp(0, _tabScroll.position.maxScrollExtent),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }),
        const SizedBox(width: 6),
        Expanded(
          child: SingleChildScrollView(
            controller: _tabScroll,
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (int i = 0; i < _schedules.length; i++) ...[
                  _dateChip(
                    i,
                    label: _dateChipLabel(_schedules[i].date),
                    selected: i == _selected,
                    onTap: () => setState(() => _selected = i),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        _arrowBtn(icon: Icons.chevron_right_rounded, onTap: () {
          _tabScroll.animateTo(
            (_tabScroll.offset + 220).clamp(0, _tabScroll.position.maxScrollExtent),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }),
      ],
    );
  }

  Widget _arrowBtn({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: const Color(0xFFF2F2F2),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(width: 36, height: 36, child: Icon(icon, color: _textPrimary)),
      ),
    );
  }

  String _dateChipLabel(DateTime d) =>
      '${_weekdayShortEN(d.weekday)}, ${d.day.toString().padLeft(2, '0')} ${_monthShortEN(d.month)}';

  Widget _dateChip(int index,
      {required String label, required bool selected, required VoidCallback onTap}) {
    return Material(
      color: selected ? _accent : const Color(0xFFF2F2F2),
      borderRadius: BorderRadius.circular(12),
      elevation: selected ? 2 : 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : _textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  // ===== Header rows =====
  Widget _timeRow(DateTime start, DateTime end) {
    return Row(
      children: [
        const Icon(Icons.access_time_rounded, size: 18, color: _textSecondary),
        const SizedBox(width: 8),
        Text('${_hhmm(start)} - ${_hhmm(end)}',
            style: const TextStyle(fontSize: _bodySize, color: _textPrimary)),
      ],
    );
  }

  Widget _titleBlock(String title) {
    return Text(
      title,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontWeight: FontWeight.w900,
        fontSize: _titleSize,
        height: 1.12,
        letterSpacing: .3,
        color: _textPrimary,
      ),
    );
  }

  Widget _locationRow(String? location) {
    if ((location ?? '').isEmpty) return const SizedBox.shrink();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.location_on_outlined, size: 18, color: _textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(location!, style: const TextStyle(fontSize: _bodySize, color: _textPrimary, height: 1.35)),
        ),
        if (widget.showViewMap)
          TextButton.icon(
            onPressed: () {},
            style: TextButton.styleFrom(
              foregroundColor: Colors.black87,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            icon: const Icon(Icons.info_outline, size: 18, color: _textSecondary),
            label: const Text('View Map'),
          ),
      ],
    );
  }

  Widget _organizerRow(String? organizer) {
    if ((organizer ?? '').isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        const Icon(Icons.mic_none_rounded, size: 18, color: _textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text('Organized by: ${organizer!}',
              style: const TextStyle(fontSize: _bodySize, color: _textPrimary)),
        ),
      ],
    );
  }

  // ===== รายละเอียดงาน =====
  Widget _descriptionSection(String? description) {
    final text = (description == null || description.trim().isEmpty) ? '-' : description.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        const Text(
          'Event Description',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        _ExpandableText(
          text: text,
          textStyle: const TextStyle(
            fontSize: _bodySize,
            height: 1.45,
            color: _textPrimary,
          ),
        ),
      ],
    );
  }

  // ===== Helpers =====
  String _hhmm(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  String _weekdayShortEN(int w) =>
      const ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'][(w + 6) % 7];
  String _monthShortEN(int m) =>
      const ['JAN','FEB','MAR','APR','MAY','JUN','JUL','AUG','SEP','OCT','NOV','DEC'][m - 1];
}

// ========= Expandable text =========
class _ExpandableText extends StatefulWidget {
  final String text;
  final int trimLines;
  final TextStyle? textStyle;
  const _ExpandableText({
    required this.text,
    this.trimLines = 3,
    this.textStyle,
  });

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final style = widget.textStyle ??
        const TextStyle(fontSize: _bodySize, height: 1.45, color: _textPrimary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.text,
          maxLines: _expanded ? null : widget.trimLines,
          overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: style,
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Text(
            _expanded ? 'less' : 'more',
            style: const TextStyle(
              decoration: TextDecoration.underline,
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}
// lib/pages/event/event_detail_page.dart
import 'package:flutter/material.dart';
import '../../models/event.dart';
import 'qa_page.dart'; // ✅ เพิ่ม import สำหรับหน้า Q&A

// ===== THEME =====
const _bg = Color(0xFFFFFFFF);
const _cardRadius = 26.0;
const _sheetRadius = 26.0;

// เขียวหลัก (ปกติ)
const _accent = Color(0xFF7FAA3B);
const _accentDark = Color(0xFF6C8F31);

// 🔴 สีแดงตอน Cancel Request
const _danger = Color(0xFFE53935);
const _dangerDark = Color(0xFFC62828);

const _textPrimary = Colors.black87;
const _textSecondary = Colors.black54;

const _titleSize = 24.0;
const _bodySize = 16.0;

// ===== Registration modes/status =====
enum EventRegMode { registerNow, requestToJoin }
enum EventRegStatus { notJoined, awaitingConfirmation, joined }

/// วัน/รอบจัดงาน
class EventDaySchedule {
  final DateTime date;
  final DateTime startTime;
  final DateTime endTime;
  EventDaySchedule({
    required this.date,
    required this.startTime,
    required this.endTime,
  });
}

class EventDetailPage extends StatefulWidget {
  const EventDetailPage.fromListItem({
    super.key,
    required this.event,
    this.commentCount = 0,
    this.overrideMode,
    this.schedules,
    this.showViewMap = false,
  });

  final AppEvent event;
  final int commentCount;
  final EventRegMode? overrideMode;
  final List<EventDaySchedule>? schedules;
  final bool showViewMap;

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  late final EventRegMode _mode = widget.overrideMode ??
      ((widget.event.isFree ?? false)
          ? EventRegMode.registerNow
          : EventRegMode.requestToJoin);

  EventRegStatus _status = EventRegStatus.notJoined;
  bool _submitting = false;

  late final List<EventDaySchedule> _schedules = widget.schedules ??
      [
        EventDaySchedule(
          date: DateTime(
            widget.event.startTime.year,
            widget.event.startTime.month,
            widget.event.startTime.day,
          ),
          startTime: widget.event.startTime,
          endTime: widget.event.endTime ??
              widget.event.startTime.add(const Duration(hours: 1)),
        )
      ];

  int _selected = 0;
  final _tabScroll = ScrollController();

  // ===== Labels =====
  String _primaryLabel() {
    switch (_mode) {
      case EventRegMode.registerNow:
        return _status == EventRegStatus.joined ? "YOU'RE IN" : "REGISTER NOW";
      case EventRegMode.requestToJoin:
        if (_status == EventRegStatus.joined) return "YOU'RE IN";
        if (_status == EventRegStatus.awaitingConfirmation) return "CANCEL REQUEST";
        return "REQUEST TO JOIN";
    }
  }

  // ===== Dynamic colors =====
  Color _primaryBgColor() {
    // รอการอนุมัติ → แสดง “CANCEL REQUEST” และใช้สีแดง
    if (_mode == EventRegMode.requestToJoin &&
        _status == EventRegStatus.awaitingConfirmation) {
      return _danger;
    }
    return _accent;
  }

  Color _primaryOverlayColor() {
    if (_mode == EventRegMode.requestToJoin &&
        _status == EventRegStatus.awaitingConfirmation) {
      return _dangerDark.withOpacity(.12);
    }
    return _accentDark.withOpacity(.12);
  }

  // ===== Enabled/Disabled =====
  bool _isPrimaryDisabled() {
    if (_submitting) return true;
    if (_status == EventRegStatus.joined) return true; // เข้าร่วมแล้ว ปิดปุ่ม
    return false; // อื่น ๆ กดได้ รวมถึงยกเลิกคำขอ
  }

  // ===== Action =====
  Future<void> _onPrimaryTap() async {
    if (_isPrimaryDisabled()) return;
    setState(() => _submitting = true);

    await Future.delayed(const Duration(milliseconds: 250));

    String toast;
    if (_mode == EventRegMode.registerNow) {
      _status = EventRegStatus.joined;
      toast = "You're in!";
    } else {
      if (_status == EventRegStatus.awaitingConfirmation) {
        // ยกเลิกคำขอ
        _status = EventRegStatus.notJoined;
        toast = "Request canceled";
      } else {
        // ส่งคำขอ
        _status = EventRegStatus.awaitingConfirmation;
        toast = "Request sent";
      }
    }

    setState(() => _submitting = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(toast)));
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    final current = _schedules[_selected];

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Event  Details',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700),
        ),
      ),

      // ปุ่มล่าง (สีเปลี่ยนตามสถานะ)
      bottomNavigationBar: _bottomPrimaryButton(),

      body: LayoutBuilder(
        builder: (context, constraints) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Container(
                width: 900,
                height: constraints.maxHeight - 20,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_cardRadius),
                  color: Colors.black,
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _heroHeaderWithImage(e),

                    Expanded(
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(_sheetRadius),
                            topRight: Radius.circular(_sheetRadius),
                          ),
                        ),
                        child: Scrollbar(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _dateTabsBar(),
                                const SizedBox(height: 8),
                                _timeRow(current.startTime, current.endTime),
                                const SizedBox(height: 14),
                                _titleBlock(e.title),
                                const SizedBox(height: 10),
                                _locationRow(e.location),
                                const SizedBox(height: 10),
                                _organizerRow(e.organizer),
                                const SizedBox(height: 18),
                                _descriptionSection(e.description),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ===== HERO (Image + Q&A pill เขียว) =====
  Widget _heroHeaderWithImage(AppEvent e) {
    return Stack(
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: (e.imageUrl == null || e.imageUrl!.isEmpty)
              ? Container(
                  color: const Color(0xFF1D242A),
                  child: const Center(
                    child: Icon(Icons.image_not_supported_outlined, color: Colors.white60, size: 42),
                  ),
                )
              : Image.network(
                  e.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFF1D242A),
                    child: const Center(
                      child: Icon(Icons.image_not_supported_outlined, color: Colors.white60, size: 42),
                    ),
                  ),
                ),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: Material(
            color: _accent,
            elevation: 3,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () {
                // ✅ นำทางไปหน้า Q&A
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => QaPage(
                      title: 'Q&A • ${e.title}',
                      organizerName: (e.organizer == null || e.organizer!.trim().isEmpty)
                          ? 'Organizer'
                          : e.organizer!.trim(),
                    ),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(14),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Text(
                  'Q&A',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===== ปุ่มหลักด้านล่าง (สีเปลี่ยนตามสถานะ) =====
  Widget _bottomPrimaryButton() {
    final bg = _primaryBgColor();
    final overlay = _primaryOverlayColor();

    return SafeArea(
      top: false,
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 20),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isPrimaryDisabled() ? null : _onPrimaryTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: bg,
              foregroundColor: Colors.white,
              elevation: 4,
              shadowColor: Colors.black26,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ).copyWith(
              overlayColor: WidgetStatePropertyAll(overlay),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_submitting) ...[
                  const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                ],
                Text(
                  _primaryLabel(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    letterSpacing: .4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===== Tabs วันที่แบบแนวนอน (แท็บที่เลือกเป็นสีเขียว) =====
  Widget _dateTabsBar() {
    return Row(
      children: [
        _arrowBtn(icon: Icons.chevron_left_rounded, onTap: () {
          _tabScroll.animateTo(
            (_tabScroll.offset - 220).clamp(0, _tabScroll.position.maxScrollExtent),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }),
        const SizedBox(width: 6),
        Expanded(
          child: SingleChildScrollView(
            controller: _tabScroll,
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (int i = 0; i < _schedules.length; i++) ...[
                  _dateChip(
                    i,
                    label: _dateChipLabel(_schedules[i].date),
                    selected: i == _selected,
                    onTap: () => setState(() => _selected = i),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        _arrowBtn(icon: Icons.chevron_right_rounded, onTap: () {
          _tabScroll.animateTo(
            (_tabScroll.offset + 220).clamp(0, _tabScroll.position.maxScrollExtent),
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }),
      ],
    );
  }

  Widget _arrowBtn({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: const Color(0xFFF2F2F2),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(width: 36, height: 36, child: Icon(icon, color: _textPrimary)),
      ),
    );
  }

  String _dateChipLabel(DateTime d) =>
      '${_weekdayShortEN(d.weekday)}, ${d.day.toString().padLeft(2, '0')} ${_monthShortEN(d.month)}';

  Widget _dateChip(int index,
      {required String label, required bool selected, required VoidCallback onTap}) {
    return Material(
      color: selected ? _accent : const Color(0xFFF2F2F2),
      borderRadius: BorderRadius.circular(12),
      elevation: selected ? 2 : 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : _textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  // ===== Header rows =====
  Widget _timeRow(DateTime start, DateTime end) {
    return Row(
      children: [
        const Icon(Icons.access_time_rounded, size: 18, color: _textSecondary),
        const SizedBox(width: 8),
        Text('${_hhmm(start)} - ${_hhmm(end)}',
            style: const TextStyle(fontSize: _bodySize, color: _textPrimary)),
      ],
    );
  }

  Widget _titleBlock(String title) {
    return Text(
      title,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontWeight: FontWeight.w900,
        fontSize: _titleSize,
        height: 1.12,
        letterSpacing: .3,
        color: _textPrimary,
      ),
    );
  }

  Widget _locationRow(String? location) {
    if ((location ?? '').isEmpty) return const SizedBox.shrink();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.location_on_outlined, size: 18, color: _textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(location!, style: const TextStyle(fontSize: _bodySize, color: _textPrimary, height: 1.35)),
        ),
        if (widget.showViewMap)
          TextButton.icon(
            onPressed: () {},
            style: TextButton.styleFrom(
              foregroundColor: Colors.black87,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            icon: const Icon(Icons.info_outline, size: 18, color: _textSecondary),
            label: const Text('View Map'),
          ),
      ],
    );
  }

  Widget _organizerRow(String? organizer) {
    if ((organizer ?? '').isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        const Icon(Icons.mic_none_rounded, size: 18, color: _textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text('Organized by: ${organizer!}',
              style: const TextStyle(fontSize: _bodySize, color: _textPrimary)),
        ),
      ],
    );
  }

  // ===== รายละเอียดงาน =====
  Widget _descriptionSection(String? description) {
    final text = (description == null || description.trim().isEmpty) ? '-' : description.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        const Text(
          'Event Description',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        _ExpandableText(
          text: text,
          textStyle: const TextStyle(
            fontSize: _bodySize,
            height: 1.45,
            color: _textPrimary,
          ),
        ),
      ],
    );
  }

  // ===== Helpers =====
  String _hhmm(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  String _weekdayShortEN(int w) =>
      const ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'][(w + 6) % 7];
  String _monthShortEN(int m) =>
      const ['JAN','FEB','MAR','APR','MAY','JUN','JUL','AUG','SEP','OCT','NOV','DEC'][m - 1];
}

// ========= Expandable text =========
class _ExpandableText extends StatefulWidget {
  final String text;
  final int trimLines;
  final TextStyle? textStyle;
  const _ExpandableText({
    required this.text,
    this.trimLines = 3,
    this.textStyle,
  });

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final style = widget.textStyle ??
        const TextStyle(fontSize: _bodySize, height: 1.45, color: _textPrimary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.text,
          maxLines: _expanded ? null : widget.trimLines,
          overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: style,
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Text(
            _expanded ? 'less' : 'more',
            style: const TextStyle(
              decoration: TextDecoration.underline,
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}
