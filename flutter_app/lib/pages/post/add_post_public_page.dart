import 'package:flutter/material.dart';
import 'add_post_private_page.dart';
import 'package:flutter_app/components/sel_category.dart';

class AddPostPublicPage extends StatefulWidget {
  const AddPostPublicPage({super.key});

  @override
  State<AddPostPublicPage> createState() => _AddPostPublicPageState();
}

class _AddPostPublicPageState extends State<AddPostPublicPage> {
  static const _brandGreen = Color(0xFF556B2F);
  static const _chipBg = Color(0xFFF3F4F6);
  static const _lavender = Color(0xFFEDE6FA);

  final _text = TextEditingController();
  final _categories = <String>['การเรียน', 'เกมเมอร์'];
  final _roles = <String>['นิสิตวิศวกรรมศาสตร์', 'สมาชิกชมรม CPSK'];

  Future<void> _openSelRoleCategory() async {
  final result = await showModalBottomSheet<FilterSheetResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent, // ให้เราคุมพื้นหลังเอง
    useSafeArea: false,                  // ไม่เว้น safe area อัตโนมัติ
    builder: (ctx) {
      return MediaQuery.removePadding(
        context: ctx,
        removeTop: true,                 // ตัด top padding ออก
        child: SafeArea(
          top: false,                    // กันซ้ำชั้น
          child: Container(
            // ถ้าอยากโค้งด้านบน คุมเองตรงนี้ (ไม่ใช่ของ showModalBottomSheet)
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            // ปกติให้กินพื้นที่สูง ~95–98% ของจอ
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.98,
            ),
            child: FilterBottomSheet(
              loadFilters: mockLoadFilters,
              initial: FilterSheetResult(
                categoryIds: _categories.toSet(),
              ),
            ),
          ),
        ),
      );
    },
  );

  if (result is FilterSheetResult) {
    setState(() {
      _categories..clear()..addAll(result.categoryIds);
    });
  }
}


  void _submit() {
    if (_text.text.trim().isEmpty) return;
    final payload = {
      'visibility': 'public',
      'content': _text.text.trim(),
      'categories': _categories,
      'roles': _roles,
    };
    debugPrint('POST payload: $payload');
    Navigator.pop(context, payload);
  }

  Widget _audienceToggle() => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PillOption(
            label: 'Public',
            icon: Icons.public,
            selected: true,
            onTap: () {},
            selectedColor: _brandGreen,
            unselectedColor: _lavender,
          ),
          const SizedBox(width: 8),
          _PillOption(
            label: 'Private',
            icon: Icons.lock,
            selected: false,
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const AddPostPrivatePage()),
            ),
            selectedColor: _brandGreen,
            unselectedColor: _lavender,
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final canPost = _text.text.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                  Expanded(child: Center(child: _audienceToggle())),
                  TextButton(
                    onPressed: canPost ? _submit : null,
                    child: Text('Post',
                        style: TextStyle(color: canPost ? _brandGreen : Colors.grey, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0xFFE9E9EC), borderRadius: BorderRadius.circular(16)),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const CircleAvatar(
                        radius: 18,
                        backgroundImage: NetworkImage(
                            'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=144'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _text,
                          onChanged: (_) => setState(() {}),
                          maxLines: null,
                          minLines: 5,
                          decoration: const InputDecoration(hintText: 'Typing....', border: InputBorder.none),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 24),
                  const _SectionLabel('Category :'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in _categories)
                        InputChip(
                          label: Text(c),
                          backgroundColor: _chipBg,
                          onDeleted: () => setState(() => _categories.remove(c)),
                        ),
                      ActionChip(
                        onPressed: _openSelRoleCategory,
                        avatar: const Icon(Icons.add, size: 18),
                        label: const Text(''),
                        backgroundColor: const Color(0xFFF3F4F6),
                        shape: StadiumBorder(side: BorderSide(color: Colors.grey.shade300)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const _SectionLabel('Role :'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final r in _roles)
                        InputChip(
                          label: Text(r),
                          backgroundColor: _chipBg,
                          onDeleted: () => setState(() => _roles.remove(r)),
                        ),
                      ActionChip(
                        onPressed: _openSelRoleCategory,
                        avatar: const Icon(Icons.add, size: 18),
                        label: const Text(''),
                        backgroundColor: const Color(0xFFF3F4F6),
                        shape: StadiumBorder(side: BorderSide(color: Colors.grey.shade300)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 80),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF5A3D1C)));
}

class _PillOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Color selectedColor;
  final Color unselectedColor;
  const _PillOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.selectedColor,
    required this.unselectedColor,
  });
  @override
  Widget build(BuildContext context) {
    final bg = selected ? selectedColor : unselectedColor;
    final fg = selected ? Colors.white : const Color(0xFF4A4A4A);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(28),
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
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}
