import 'package:flutter/material.dart';
import '../../models/event_eclair.dart';
import '../../services/event_api.dart';

const _brand = Color(0xFF556B2F);
const _mint = Color(0xFFE6F0E6);
const _pillBg = Color(0xFFE9F2EA);

class EventDetailPage extends StatefulWidget {
  static const routeName = '/event-detail';

  final String eventId;

  /// ใช้กรณีรู้ล่วงหน้าว่าเป็น Register หรือ Request
  /// ถ้าไม่ส่ง จะเอาจาก API
  final RegistrationMode? initialMode;

  const EventDetailPage({
    super.key,
    required this.eventId,
    this.initialMode,
  });

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  final _api = EventApi();
  EventDetail? _event;
  bool _loading = true;
  String? _error;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final e = await _api.fetchEvent(widget.eventId);
      // หากผู้สร้างรู้โหมดไว้ล่วงหน้า ให้ override ได้
      final merged = widget.initialMode == null
          ? e
          : e.copyWith().copyWith(myStatus: e.myStatus)
              .copyWith(); // no change, just to keep pattern clear
      setState(() {
        _event = merged;
      });
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      if (mounted) setState(() {});
    }
  }

  String _primaryLabel(EventDetail e) {
    switch (e.regMode) {
      case RegistrationMode.registerNow:
        switch (e.myStatus) {
          case RegistrationStatus.joined:
            return "YOU'RE IN";
          default:
            return "REGISTER NOW";
        }
      case RegistrationMode.requestToJoin:
        switch (e.myStatus) {
          case RegistrationStatus.awaitingConfirmation:
            return "AWAITING CONFIRMATION";
          case RegistrationStatus.joined:
            return "YOU'RE IN";
          default:
            return "REQUEST TO JOIN";
        }
    }
  }

  bool _isPrimaryDisabled(EventDetail e) {
    // disable เมื่อสถานะสุดท้ายแล้ว หรือกำลังยิง API
    if (_submitting) return true;
    if (e.regMode == RegistrationMode.registerNow &&
        e.myStatus == RegistrationStatus.joined) return true;
    if (e.regMode == RegistrationMode.requestToJoin &&
        (e.myStatus == RegistrationStatus.awaitingConfirmation ||
            e.myStatus == RegistrationStatus.joined)) return true;
    return false;
  }

  Future<void> _onPrimaryTap() async {
    final e = _event;
    if (e == null || _isPrimaryDisabled(e)) return;

    setState(() => _submitting = true);
    try {
      RegistrationStatus next;
      if (e.regMode == RegistrationMode.registerNow) {
        next = await _api.registerNow(e.id); // ควรได้ joined
      } else {
        next = await _api.requestJoin(e.id); // ควรได้ awaitingConfirmation
      }
      setState(() {
        _event = e.copyWith(myStatus: next);
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_primaryLabel(_event!))),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Action failed: $err')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        title: Text('Event  Details',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: Colors.black87,
              letterSpacing: 0.2,
            )),
      ),
      body: _buildBody(),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('เกิดข้อผิดพลาด', style: TextStyle(color: Colors.red[700])),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _load, child: const Text('ลองใหม่'))
          ],
        ),
      );
    }
    final e = _event!;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24 + 88), // เว้นพื้นที่ให้ปุ่มล่าง
      child: Container(
        decoration: BoxDecoration(
          color: _mint,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _headerRow(e),
            const SizedBox(height: 8),
            Text('📍 ${e.location}   ผู้จัด : ${e.host}',
                style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
            _cover(e),
            const SizedBox(height: 12),
            _chipsSection(e),
            const SizedBox(height: 12),
            _scheduleBox(e),
            const SizedBox(height: 12),
            _availableFor(e),
            const SizedBox(height: 8),
            _description(e),
          ],
        ),
      ),
    );
  }

  Widget _headerRow(EventDetail e) {
    return Row(
      children: [
        Text(e.dateHeader,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
            )),
        const SizedBox(width: 16),
        Expanded(
          child: Text(e.title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 20,
              )),
        ),
      ],
    );
  }

  Widget _cover(EventDetail e) {
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: 3 / 4,
          child: Image.network(
            e.coverImage,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: Colors.white,
              child: const Center(child: Icon(Icons.image_not_supported_outlined)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chipsSection(EventDetail e) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Label('Category :'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: e.categories
              .map((c) => _pill(c, leading: Icons.category_outlined))
              .toList(),
        ),
        const SizedBox(height: 8),
        const _Label('Date & Time 🗓️'),
      ],
    );
  }

  Widget _scheduleBox(EventDetail e) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: e.slots
            .map((s) => Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 64,
                        child: Text(s.dateLabel,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.timeRange,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontFeatures: []),
                        ),
                      ),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
  }

  Widget _availableFor(EventDetail e) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Label('Available for :'),
        Wrap(
          spacing: 8,
          children: e.availableFor.map((r) => _pill(r)).toList(),
        ),
      ],
    );
  }

  Widget _description(EventDetail e) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Label('Description :'),
        _ExpandableText(text: e.description),
      ],
    );
  }

  Widget _pill(String text, {IconData? leading}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _pillBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[
            Icon(leading, size: 14, color: Colors.black87),
            const SizedBox(width: 6),
          ],
          Text(text, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final e = _event;
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 8,
              offset: Offset(0, -2),
            )
          ],
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            _iconBubble(
              icon: Icons.chat_bubble_outline_rounded,
              onTap: () {
                // TODO: เปิดแชท/คอมเมนต์ของอีเวนต์
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Open event chat…')),
                );
              },
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: (e == null || _isPrimaryDisabled(e)) ? null : _onPrimaryTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _brand,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_submitting) ...[
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      e == null ? '...' : _primaryLabel(e),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconBubble({required IconData icon, VoidCallback? onTap}) {
    return Material(
      color: _mint,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: const SizedBox(
          width: 48,
          height: 48,
          child: Icon(Icons.chat_bubble_outline_rounded, color: Colors.black87),
        ),
      ),
    );
  }
}

/// --------- Widgets ย่อย ---------
class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _ExpandableText extends StatefulWidget {
  final String text;
  final int trimLines;
  const _ExpandableText({required this.text, this.trimLines = 2});

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.text,
          maxLines: _expanded ? null : widget.trimLines,
          overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
          style: style,
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Text(
            _expanded ? 'less' : 'more',
            style: const TextStyle(
              decoration: TextDecoration.underline,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
