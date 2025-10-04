import 'package:flutter/material.dart';

/// ===== THEME =====
const _bg = Color(0xFFFFFFFF);
const _brand = Color(0xFF3E6B3E);      // เขียวแบรนด์เข้ม (ฝั่งผู้ใช้/คำถาม)
const _brandSoft = Color(0xFFE9F2EA);  // เขียวอ่อนพื้น/แท็ก
const _organizerBubble = Color(0xFFF7F7F7); // พื้นฟองผู้จัด
const _textPrimary = Colors.black87;
const _textSecondary = Colors.black54;
const _accent = Color(0xFF7FAA3B);     // เขียวรอง

/// บทบาทผู้สนทนา
enum QaRole { user, organizer }

/// โมเดลข้อความ
class QaMessage {
  final String id;
  final QaRole role;       // user = คำถาม, organizer = คำตอบ
  final String text;
  final DateTime time;
  final bool sending;      // สถานะกำลังส่ง (โชว์จุดๆ)
  const QaMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.time,
    this.sending = false,
  });
}

/// หน้าหลัก Q&A
class QaPage extends StatefulWidget {
  final String title;         // เช่น “ถามผู้จัดงานวิ่ง 2025”
  final String organizerName; // ชื่อผู้จัด (แสดงบนบับเบิล)
  const QaPage({
    super.key,
    required this.title,
    required this.organizerName,
  });

  @override
  State<QaPage> createState() => _QaPageState();
}

class _QaPageState extends State<QaPage> {
  final _messages = <QaMessage>[
    QaMessage(
      id: 'm1',
      role: QaRole.user,
      text: 'สวัสดีครับ อยากทราบว่างานเริ่มกี่โมง และมีที่จอดรถไหมครับ?',
      time: DateTime.now().subtract(const Duration(minutes: 35)),
    ),
    QaMessage(
      id: 'm2',
      role: QaRole.organizer,
      text:
          'สวัสดีค่ะ งานเริ่มลงทะเบียน 06:00 น. ปล่อยตัว 07:00 น. มีลานจอดรถด้านหน้าศูนย์กีฬา ~200 คันค่ะ',
      time: DateTime.now().subtract(const Duration(minutes: 30)),
    ),
    QaMessage(
      id: 'm3',
      role: QaRole.user,
      text: 'ถ้าฝนตกยังจัดตามปกติไหมครับ?',
      time: DateTime.now().subtract(const Duration(minutes: 8)),
    ),
    QaMessage(
      id: 'm4',
      role: QaRole.organizer,
      text:
          'จัดตามปกติค่ะ แต่ถ้าฝนแรง/พายุ เราจะประกาศเลื่อนในหน้าอีเวนต์และส่งอีเมลให้ผู้สมัครทันทีค่ะ',
      time: DateTime.now().subtract(const Duration(minutes: 5)),
    ),
  ];

  final _inputCtl = TextEditingController();
  final _scrollCtl = ScrollController();

  @override
  void dispose() {
    _inputCtl.dispose();
    _scrollCtl.dispose();
    super.dispose();
  }

  void _send() {
    final text = _inputCtl.text.trim();
    if (text.isEmpty) return;

    // ใส่ข้อความฝั่งผู้ใช้ (คำถาม)
    final temp = QaMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: QaRole.user,
      text: text,
      time: DateTime.now(),
      sending: true, // สถานะกำลังส่ง (เดโม่)
    );

    setState(() {
      _messages.add(temp);
      _inputCtl.clear();
    });

    // เดโม่ “ส่งแล้วสำเร็จ” หลัง 700ms
    Future.delayed(const Duration(milliseconds: 700), () {
      final idx = _messages.indexWhere((m) => m.id == temp.id);
      if (idx != -1 && mounted) {
        setState(() {
          _messages[idx] = QaMessage(
            id: temp.id,
            role: temp.role,
            text: temp.text,
            time: temp.time,
            sending: false,
          );
        });
        _jumpToBottom();
      }
    });

    _jumpToBottom();
  }

  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtl.hasClients) {
        _scrollCtl.animateTo(
          _scrollCtl.position.maxScrollExtent + 120.0,
          curve: Curves.easeOut,
          duration: const Duration(milliseconds: 250),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.6,
        titleSpacing: 0.0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title,
                style: const TextStyle(
                  color: _textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 18.0,
                )),
            const SizedBox(height: 4.0),
            Row(
              children: [
                _roleChip('ฉัน (ผู้ถาม)', _brand),
                const SizedBox(width: 8.0),
                _roleChip('${widget.organizerName} (ผู้จัด)', _textSecondary),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          const _StickyHintBanner(),
          Expanded(
            child: ListView.separated(
              controller: _scrollCtl,
              padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
              itemBuilder: (_, i) {
                final m = _messages[i];
                final isUser = m.role == QaRole.user;
                return _MessageBubble(
                  text: m.text,
                  time: m.time,
                  isUser: isUser,
                  sending: m.sending,
                  organizerName: widget.organizerName,
                );
              },
              separatorBuilder: (_, __) => const SizedBox(height: 8.0),
              itemCount: _messages.length,
            ),
          ),
          const Divider(height: 1.0),
          _Composer(
            controller: _inputCtl,
            onSend: _send,
          ),
        ],
      ),
    );
  }

  Widget _roleChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: color == _brand ? _brandSoft : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(
          color: color == _brand ? _brand : Colors.grey.shade300,
          width: 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8.0, height: 8.0,
            decoration: BoxDecoration(
              color: color == _brand ? _brand : _textSecondary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6.0),
          Text(
            label,
            style: TextStyle(
              color: color == _brand ? _brand : _textSecondary,
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// แถบแจ้งเตือนด้านบนให้เข้าใจรูปแบบ Q&A
class _StickyHintBanner extends StatelessWidget {
  const _StickyHintBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _brandSoft,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      child: Row(
        children: const [
          Icon(Icons.info_outline, size: 18.0, color: _brand),
          SizedBox(width: 8.0),
          Expanded(
            child: Text(
              'ฟอง “สีเขียว–ชิดขวา” = คำถามของคุณ • ฟอง “สีเทา–ชิดซ้าย” = คำตอบจากผู้จัด',
              style: TextStyle(color: _brand, fontSize: 12.0, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// ฟองข้อความ (Bubble) แยกฝั่งชัดเจน
class _MessageBubble extends StatelessWidget {
  final String text;
  final DateTime time;
  final bool isUser;
  final bool sending;
  final String organizerName;

  const _MessageBubble({
    required this.text,
    required this.time,
    required this.isUser,
    required this.sending,
    required this.organizerName,
  });

  @override
  Widget build(BuildContext context) {
    final align = isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18.0),
      topRight: const Radius.circular(18.0),
      bottomLeft: Radius.circular(isUser ? 18.0 : 4.0),
      bottomRight: Radius.circular(isUser ? 4.0 : 18.0),
    );

    final bubbleColor = isUser ? _brand : _organizerBubble;
    final textColor = isUser ? Colors.white : _textPrimary;

    return Column(
      crossAxisAlignment: align,
      children: [
        if (!isUser)
          Padding(
            padding: const EdgeInsets.only(left: 8.0, bottom: 4.0),
            child: Text(
              organizerName,
              style: const TextStyle(fontSize: 11.0, color: _textSecondary, fontWeight: FontWeight.w600),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            if (!isUser) const _Avatar(isOrganizer: true),
            if (!isUser) const SizedBox(width: 8.0),
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: radius,
                  border: isUser ? null : Border.all(color: Colors.grey.shade300, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 6.0,
                      offset: const Offset(0.0, 2.0),
                    )
                  ],
                ),
                child: Column(
                  crossAxisAlignment:
                      isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Text(text, style: TextStyle(color: textColor, fontSize: 15.0, height: 1.3)),
                    const SizedBox(height: 4.0),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (sending && isUser)
                          const _DotLoader(),
                        Text(
                          _fmtTime(time),
                          style: TextStyle(
                            color: isUser ? Colors.white70 : Colors.black45,
                            fontSize: 11.0,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (isUser) const SizedBox(width: 8.0),
            if (isUser) const _Avatar(isOrganizer: false),
          ],
        ),
      ],
    );
  }

  String _fmtTime(DateTime t) {
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

/// อวตารเล็ก ๆ แยกฝั่ง
class _Avatar extends StatelessWidget {
  final bool isOrganizer;
  const _Avatar({required this.isOrganizer});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 14.0,
      backgroundColor: isOrganizer ? _accent : _brand,
      child: Icon(
        isOrganizer ? Icons.verified : Icons.person,
        size: 14.0,
        color: Colors.white,
      ),
    );
  }
}

/// แถบพิมพ์ข้อความด้านล่าง
class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  const _Composer({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12.0, 8.0, 12.0, 12.0),
        color: Colors.white,
        child: Row(
          children: [
            _attachButton(),
            const SizedBox(width: 8.0),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(18.0),
                  border: Border.all(color: Colors.grey.shade300, width: 1.0),
                ),
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    hintText: 'พิมพ์คำถามถึงผู้จัด…',
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            _sendButton(),
          ],
        ),
      ),
    );
  }

  Widget _attachButton() {
    return IconButton(
      onPressed: () {},
      icon: const Icon(Icons.attach_file),
      tooltip: 'แนบรูป/ไฟล์',
    );
  }

  Widget _sendButton() {
    return InkWell(
      borderRadius: BorderRadius.circular(18.0),
      onTap: onSend,
      child: Container(
        padding: const EdgeInsets.all(12.0),
        decoration: const BoxDecoration(
          color: _brand,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.send, color: Colors.white, size: 18.0),
      ),
    );
  }
}

/// จุด ๆ โหลดระหว่างกำลังส่ง
class _DotLoader extends StatefulWidget {
  const _DotLoader();
  @override
  State<_DotLoader> createState() => _DotLoaderState();
}

class _DotLoaderState extends State<_DotLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
    _anim = Tween<double>(begin: 0.0, end: 1.0).animate(_ctl);
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        final p = _anim.value;
        return Padding(
          padding: const EdgeInsets.only(right: 6.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final scale = 1.0 + (i == (p * 3.0).floor() ? 0.3 : 0.0);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.0),
                child: Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 4.0, height: 4.0,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
