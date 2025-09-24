import 'package:flutter/material.dart';
import 'add_post_public_page.dart';

const _brand = Color(0xFF3E6B3E);      // เขียวแบรนด์เข้ม
const _brandSoft = Color(0xFFE9F2EA);  // เขียวอ่อนพื้น/แท็ก
const _pillUnsel = Color(0xFFF0ECFF);  // ม่วงอ่อนปุ่มที่ไม่ได้เลือก
const _ink2 = Color(0xFF4A4A4A); 
const _cardBg     = Colors.white;

class AddPostPrivatePage extends StatefulWidget {
  /// ใส่ชื่อ route ของ "หน้าก่อนหน้า" ที่อยากย้อนกลับ (เช่น '/home' หรือ AppShell.routeName)
  final String? returnToRouteName;

  const AddPostPrivatePage({super.key, this.returnToRouteName});

  @override
  State<AddPostPrivatePage> createState() => _AddPostPrivatePageState();
}

class _VisibilityPill extends StatelessWidget {
  const _VisibilityPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _brandSoft,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        children: const [
          Icon(Icons.visibility_off_outlined, size: 16, color: _brand),
          SizedBox(width: 6),
          Text('Private', style: TextStyle(color: _brand, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}


class _AddPostPrivatePageState extends State<AddPostPrivatePage> {
  // ===== Theme tokens =====
    

  // ===== State =====
  final _text = TextEditingController();
  final _categories = <String>['การเรียน', 'เกมเมอร์'];
  final _roles = <String>['นิสิตวิศวกรรมศาสตร์', 'สมาชิกชมรม CPSK'];

  static const int _maxChars = 800;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  // ===== Navigation helpers =====
  void _cancel() {
    final nav = Navigator.of(context, rootNavigator: true);
    if (widget.returnToRouteName != null) {
      nav.popUntil((route) => route.settings.name == widget.returnToRouteName);
    } else {
      nav.maybePop();
    }
  }

  void _goPublic() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) =>
            AddPostPublicPage(returnToRouteName: widget.returnToRouteName),
        transitionsBuilder: (_, anim, __, child) {
          // สไลด์นุ่ม ๆ
          final offset = Tween(begin: const Offset(0.1, 0), end: Offset.zero)
              .chain(CurveTween(curve: Curves.easeOutCubic))
              .animate(anim);
          final fade = Tween(begin: 0.0, end: 1.0).animate(anim);
          return FadeTransition(opacity: fade, child: SlideTransition(position: offset, child: child));
        },
        transitionDuration: const Duration(milliseconds: 220),
        fullscreenDialog: true,
      ),
    );
  }

  // ===== Data helpers =====
  Future<void> _addTag(List<String> target, String title) async {
    final c = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('เพิ่ม $title'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'พิมพ์ชื่อ…',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('ยกเลิก')),
          FilledButton(
            onPressed: () => Navigator.pop(context, c.text.trim()),
            child: const Text('เพิ่ม'),
          ),
        ],
      ),
    );
    if ((value ?? '').isNotEmpty && !target.contains(value)) {
      setState(() => target.add(value!));
    }
  }

  void _submit() {
    final content = _text.text.trim();
    if (content.isEmpty) return;
    final payload = {
      'visibility': 'private',
      'content': content,
      'categories': _categories,
      'roles': _roles,
    };
    debugPrint('POST payload (private): $payload');
    Navigator.pop(context, payload);
  }

  // ===== UI building blocks =====
  Widget _audiencePills() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Pill(
          label: 'Public',
          icon: Icons.public,
          selected: false,
          selectedColor: _brand,
          unselectedColor: _pillUnsel,
          onTap: _goPublic,
        ),
        const SizedBox(width: 10),
        _Pill(
          label: 'Private',
          icon: Icons.lock,
          selected: true,
          selectedColor: _brand,
          unselectedColor: _pillUnsel,
          onTap: () {}, // already here
        ),
      ],
    );
  }

  Widget _composerCard() {
    return Container(
      decoration: BoxDecoration(
        color: _cardBg.withOpacity(0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            radius: 20,
            backgroundImage: NetworkImage(
              'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=160',
            ),
          ),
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
                hintStyle: TextStyle(color: Colors.black38),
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

  Widget _section(String title, List<String> items, VoidCallback onAdd) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: title),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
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

  Widget _attachmentsToolbar() {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: Colors.black12),
      borderRadius: BorderRadius.circular(14),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: const [
          _ToolIcon(icon: Icons.image_outlined, label: 'Picture'),
          SizedBox(width: 8),
          _ToolIcon(icon: Icons.tag_outlined, label: 'Hashtag'),
          SizedBox(width: 8),
          _ToolIcon(icon: Icons.alternate_email, label: 'Mention'),
          SizedBox(width: 8),
          _ToolIcon(icon: Icons.link_outlined, label: 'Link'),
          SizedBox(width: 12),
          _VisibilityPill(), // ชิป Private ด้านขวา
          SizedBox(width: 6),
        ],
      ),
    ),
  );
}


  @override
  Widget build(BuildContext context) {
    final chars = _text.text.characters.length;
    final canPost = _text.text.trim().isNotEmpty && chars <= _maxChars;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF8),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ===== App bar =====
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _cancel,
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Cancel',
                  ),
                  Expanded(
                    child: Center(child: _audiencePills()),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: canPost ? _submit : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: canPost ? _brand : Colors.black26,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: canPost ? 1 : 0,
                    ),
                    child: const Text('Post'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // ===== Body =====
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _composerCard(),
                    const SizedBox(height: 18),

                    _attachmentsToolbar(),
                    const SizedBox(height: 22),

                    _section('Category', _categories, () => _addTag(_categories, 'Category')),
                    const SizedBox(height: 18),
                    _section('Role', _roles, () => _addTag(_roles, 'Role')),
                  ],
                ),
              ),
            ),

            // ===== Bottom bar (character counter + safe inset) =====
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 10,
                  bottom: 10 + MediaQuery.of(context).viewPadding.bottom,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 12,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Text(
                      '$chars/$_maxChars',
                      style: TextStyle(
                        color: chars > _maxChars ? Colors.red.shade700 : Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: canPost ? _submit : null,
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: const Text('Post'),
                      style: FilledButton.styleFrom(
                        backgroundColor: canPost ? _brand : Colors.black26,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: canPost ? 1 : 0,
                      ),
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
}

/* ===================== Small Widgets ===================== */

class _Pill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color selectedColor;
  final Color unselectedColor;
  final VoidCallback onTap;

  const _Pill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.selectedColor,
    required this.unselectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected ? selectedColor : unselectedColor;
    final fg = selected ? Colors.white : const Color(0xFF4A4A4A);

    return InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(28),
          boxShadow: selected
              ? [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, 2))]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: fg, size: 16),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.8,
            color: Color(0xFF2F2F2F),
            letterSpacing: .2,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _brandSoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'ปรับเพื่อเจาะจงผู้ชม',
            style: TextStyle(fontSize: 11, color: _brand),
          ),
        )
      ],
    );
  }
}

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
        onTap: () {}, // TODO: แนบไฟล์/แฮชแท็ก/เมนชัน ฯลฯ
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
