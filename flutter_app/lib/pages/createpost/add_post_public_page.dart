import 'package:flutter/material.dart';
import 'add_post_private_page.dart';

// ===== tokens =====
const _brand = Color(0xFF3E6B3E);
const _brandSoft = Color(0xFFE9F2EA);
const _pillUnsel = Color(0xFFF0ECFF);
const _cardBg = Colors.white;

/// หน้าเขียนโพสต์แบบ Public
class AddPostPublicPage extends StatefulWidget {
  final String? returnToRouteName;
  const AddPostPublicPage({super.key, this.returnToRouteName});

  @override
  State<AddPostPublicPage> createState() => _AddPostPublicPageState();
}

class _AddPostPublicPageState extends State<AddPostPublicPage> {
  final _text = TextEditingController();
  final _categories = <String>['การเรียน', 'เกมเมอร์'];
  final _roles = <String>['นิสิตวิศวกรรมศาสตร์', 'สมาชิกชมรม CPSK'];
  static const _maxChars = 800;
  bool _isPublic = true; // สวิตช์สถานะ

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  // ---------- nav ----------
  void _cancel() {
    final nav = Navigator.of(context, rootNavigator: true);
    final name = widget.returnToRouteName;
    if (name != null) {
      nav.popUntil((r) => r.settings.name == name);
    } else {
      nav.maybePop();
    }
  }

  void _goPrivate() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) =>
            AddPostPrivatePage(returnToRouteName: widget.returnToRouteName),
        transitionsBuilder: (_, anim, __, child) {
            final slide = Tween(begin: const Offset(0.08,0), end: Offset.zero)
              .chain(CurveTween(curve: Curves.easeOutCubic))
              .animate(anim);
            final fade = Tween(begin: 0.0, end: 1.0).animate(anim);
            return FadeTransition(opacity: fade, child: SlideTransition(position: slide, child: child));
        },
        transitionDuration: const Duration(milliseconds: 220),
        fullscreenDialog: true,
      ),
    );
  }

  // ---------- data ----------
  Future<void> _addTag(List<String> target, String title) async {
    final c = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('เพิ่ม $title'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('ยกเลิก')),
          FilledButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('เพิ่ม')),
        ],
      ),
    );
    if ((v ?? '').isNotEmpty && !target.contains(v)) setState(() => target.add(v!));
  }

  void _submit() {
    final content = _text.text.trim();
    if (content.isEmpty) return;
    final payload = {
      'visibility': _isPublic ? 'public' : 'private',
      'content': content,
      'categories': _categories,
      'roles': _roles,
    };
    debugPrint('POST payload (public): $payload');
    Navigator.pop(context, payload);
  }

  // ---------- UI blocks ----------
  Widget _visibilitySwitch() {
    // สวิตช์แบบ “แคปซูล” + ไอคอน & label
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _pillUnsel,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_isPublic ? Icons.public : Icons.lock,
              size: 16, color: _isPublic ? _brand : Colors.black54),
          const SizedBox(width: 6),
          Text(_isPublic ? 'Public' : 'Private',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: _isPublic ? _brand : Colors.black87,
              )),
          const SizedBox(width: 8),
          Switch(
            value: _isPublic,
            onChanged: (v) {
              if (!v) {
                // เลื่อนไป Private ตามฟลโว์เดิม
                _goPrivate();
              } else {
                setState(() => _isPublic = true);
              }
            },
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            activeColor: Colors.white,
            activeTrackColor: _brand,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: Colors.black26,
          ),
        ],
      ),
    );
  }

  Widget _composerCard() {
    return Container(
      decoration: BoxDecoration(
        color: _cardBg.withOpacity(0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 14, offset: const Offset(0,6))],
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(radius: 20, backgroundColor: Color(0xFFEDEDED)),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _text,
              onChanged: (_) => setState(() {}),
              maxLines: null,
              minLines: 6,
              maxLength: _maxChars,
              decoration: const InputDecoration(
                hintText: 'อยากเล่าอะไรให้ทุกคนรู้บ้าง?',
                border: InputBorder.none,
                counterText: '',
              ),
              style: const TextStyle(fontSize: 16, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _attachmentsToolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white, border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(14),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(),
        child: Row(
          children: const [
            _ToolIcon(icon: Icons.image_outlined, label: 'รูป'),
            SizedBox(width: 8),
            _ToolIcon(icon: Icons.tag_outlined, label: '#แฮชแท็ก'),
            SizedBox(width: 8),
            _ToolIcon(icon: Icons.alternate_email, label: 'เมนชัน'),
            SizedBox(width: 8),
            _ToolIcon(icon: Icons.link_outlined, label: 'ลิงก์'),
            SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<String> items, VoidCallback onAdd) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.8, color: Color(0xFF2F2F2F))),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: _brandSoft, borderRadius: BorderRadius.circular(8)),
            child: const Text('ปรับเพื่อเจาะจงผู้ชม', style: TextStyle(fontSize: 11, color: _brand)),
          ),
        ]),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10, runSpacing: 10,
          children: [
            for (final it in items)
              InputChip(
                label: Text(it),
                backgroundColor: _brandSoft,
                labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                onDeleted: () => setState(() => items.remove(it)),
              ),
            ActionChip(
              onPressed: onAdd,
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('เพิ่ม'),
              backgroundColor: Colors.grey.shade100,
              shape: StadiumBorder(side: BorderSide(color: Colors.grey.shade300)),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final chars = _text.text.characters.length;
    final canPost = _text.text.trim().isNotEmpty && chars <= _maxChars;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF8),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: canPost ? _submit : null,
        label: const Text('Post'),
        icon: const Icon(Icons.send_rounded, size: 18),
        backgroundColor: canPost ? _brand : Colors.black26,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // App bar (ไม่มีปุ่ม Post บนนี้แล้ว)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              child: Row(
                children: [
                  IconButton(onPressed: _cancel, icon: const Icon(Icons.close_rounded)),
                  Expanded(child: Center(child: _visibilitySwitch())),
                  const SizedBox(width: 48), // balance ขวา (แทนที่ตำแหน่งปุ่ม Post เดิม)
                ],
              ),
            ),
            const Divider(height: 1),

            // Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _composerCard(),
                    const SizedBox(height: 14),
                    _attachmentsToolbar(),
                    const SizedBox(height: 18),
                    // ปล่อย Category/Role ตามของเดิม
                    _section('Category', _categories, () => _addTag(_categories, 'Category')),
                    const SizedBox(height: 18),
                    _section('Role', _roles, () => _addTag(_roles, 'Role')),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),

            // Counter เล็ก ๆ ล่างซ้าย
            Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  bottom: 16 + MediaQuery.of(context).viewPadding.bottom,
                ),
                child: Text(
                  '$chars/$_maxChars',
                  style: TextStyle(
                    color: chars > _maxChars ? Colors.red.shade700 : Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ========== small widgets ========== */
class _ToolIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  const _ToolIcon({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              Icon(icon, size: 18, color: Colors.black87),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
