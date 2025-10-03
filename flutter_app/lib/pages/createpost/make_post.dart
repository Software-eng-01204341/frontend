import 'package:flutter/material.dart';

class ProfileApi {
  static String _myUsername = 'user123';
  static String _myPhoneNumber = '0123456789';
  static List<String> _myRoles = ['นิสิตวิศวกรรมศาสตร์', 'สมาชิกชมรม CPSK'];

  static final List<String> _availableRoles = [
    'นิสิตวิศวกรรมศาสตร์',
    'สมาชิกชมรม CPSK',
    'อาจารย์',
    'เจ้าหน้าที่'
  ];

  // --- Categories mock API ---
  static final List<String> _availableCategories = [
    'Marketplace',
    'Study',
    'Events',
    'Lifestyle',
    'Jobs',
  ];

  static Future<List<String>> fetchAvailableCategories() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return List<String>.from(_availableCategories);
  }

  static Future<List<String>> fetchAvailableRoles() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return List<String>.from(_availableRoles);
  }

  static Future<String> fetchMyUsername() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _myUsername;
  }

  static Future<String> fetchMyPhoneNumber() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _myPhoneNumber;
  }

  static Future<void> updateMyPhoneNumber(String newPhone) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _myPhoneNumber = newPhone;
  }

  static Future<List<String>> fetchMyRoles() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List<String>.from(_myRoles);
  }

  static Future<void> addMyRole(String role) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final r = role.trim();
    if (r.isNotEmpty && !_myRoles.contains(r)) {
      _myRoles.add(r);
    }
  }

  static Future<void> removeMyRole(String role) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _myRoles.remove(role);
  }

  static Future<void> createPost({
    required bool isPublic,
    required String content,
    required List<String> roles,
    required List<String> categories,
  }) async {
    // simulate network latency
    await Future.delayed(const Duration(milliseconds: 500));
    // In a real app, send HTTP POST here. For now, log to console.
    debugPrint('[POST] privacy=${isPublic ? 'public' : 'private'}');
    debugPrint('[POST] content="$content"');
    debugPrint('[POST] roles=$roles');
    debugPrint('[POST] categories=$categories');
  }
}

class MakePostPage extends StatefulWidget {
  const MakePostPage({super.key});

  @override
  State<MakePostPage> createState() => _MakePostPageState();
}

class _MakePostPageState extends State<MakePostPage> {
  late Future<List<String>> _rolesFut;
  final ValueNotifier<List<String>> _rolesNotifier =
      ValueNotifier<List<String>>(<String>[]);
  final ValueNotifier<List<String>> _categoriesNotifier =
      ValueNotifier<List<String>>(<String>[]);
  final TextEditingController _postController = TextEditingController();
  bool _isPublic = true;

  // เก็บสถานะหมวดหมู่ที่เลือก (สำหรับซิงค์กับ notifier)
  final Set<String> _selectedCategories = {};

  @override
  void initState() {
    super.initState();
    _rolesFut = ProfileApi.fetchMyRoles();
    ProfileApi.fetchMyRoles().then((list) {
      if (mounted) _rolesNotifier.value = List<String>.from(list);
    });
    if (_selectedCategories.isNotEmpty) {
      _categoriesNotifier.value = _selectedCategories.toList();
    }
  }

  Future<void> _addRole() async {
    final current = await ProfileApi.fetchMyRoles();
    final all = await ProfileApi.fetchAvailableRoles();

    final Set<String> selected = {...current};

    final TextEditingController _roleSearchCtrl = TextEditingController();
    String _roleQuery = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final media = MediaQuery.of(ctx);
        return Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: Center(
            child: Container(
              width: media.size.width * 0.94,
              margin: const EdgeInsets.symmetric(vertical: 20),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    blurRadius: 20,
                    color: Color(0x14000000),
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: StatefulBuilder(
                builder: (ctx, setSB) {
                  final filtered = _roleQuery.isEmpty
                      ? all
                      : all
                          .where((r) => r
                              .toLowerCase()
                              .contains(_roleQuery.toLowerCase()))
                          .toList();

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // drag handle
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5E5EA),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),

                      // title + count
                      Row(
                        children: [
                          const Text(
                            'Choose role',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF2F4F7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('${selected.length}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700)),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Done',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),

                      // search box
                      TextField(
                        controller: _roleSearchCtrl,
                        onChanged: (v) => setSB(() => _roleQuery = v),
                        decoration: InputDecoration(
                          hintText: 'ค้นหาบทบาท...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: const Color(0xFFF6F6F6),
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFE5E5EA)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // selected preview chips
                      if (selected.isNotEmpty) ...[
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: selected
                              .map((r) => _pillChip(
                                    text: r,
                                    onRemove: () async {
                                      setSB(() => selected.remove(r));
                                      _rolesNotifier.value =
                                          selected.toList();
                                      await ProfileApi.removeMyRole(r);
                                      if (mounted) {
                                        setState(() => _rolesFut =
                                            ProfileApi.fetchMyRoles());
                                      }
                                    },
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // list
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: media.size.height * 0.45,
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (ctx, i) {
                            final r = filtered[i];
                            final isOn = selected.contains(r);
                            return InkWell(
                              onTap: () async {
                                setSB(() {
                                  if (isOn) {
                                    selected.remove(r);
                                  } else {
                                    selected.add(r);
                                  }
                                });
                                _rolesNotifier.value = selected.toList();
                                if (isOn) {
                                  await ProfileApi.removeMyRole(r);
                                } else {
                                  await ProfileApi.addMyRole(r);
                                }
                                if (mounted) {
                                  setState(() => _rolesFut =
                                      ProfileApi.fetchMyRoles());
                                }
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: const Color(0xFFE5E5EA)),
                                  color: isOn
                                      ? const Color(0xFFF5FFF8)
                                      : Colors.white,
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 14,
                                      backgroundColor: isOn
                                          ? const Color(0xFF0E4E3A)
                                          : const Color(0xFFEAEAEA),
                                      child: Icon(
                                        isOn
                                            ? Icons.check_rounded
                                            : Icons.person_outline,
                                        size: 16,
                                        color: isOn
                                            ? Colors.white
                                            : Colors.black54,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(r,
                                          style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600)),
                                    ),
                                    const SizedBox(width: 8),
                                    AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 150),
                                      child: isOn
                                          ? const Icon(Icons.check_circle,
                                              color: Color(0xFF0E4E3A))
                                          : const Icon(
                                              Icons.radio_button_unchecked,
                                              color: Color(0xFFB9B9C3)),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  // --- Category Picker ---
  Future<void> _openCategoryPicker() async {
    final all = await ProfileApi.fetchAvailableCategories();
    final Set<String> selected = <String>{..._categoriesNotifier.value};

    final TextEditingController _catSearchCtrl = TextEditingController();
    String _catQuery = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final media = MediaQuery.of(ctx);
        return Padding(
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: Center(
            child: Container(
              width: media.size.width * 0.94,
              margin: const EdgeInsets.symmetric(vertical: 20),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    blurRadius: 20,
                    color: Color(0x14000000),
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: StatefulBuilder(
                builder: (ctx, setSB) {
                  final filtered = _catQuery.isEmpty
                      ? all
                      : all
                          .where((c) => c
                              .toLowerCase()
                              .contains(_catQuery.toLowerCase()))
                          .toList();

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5E5EA),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          const Text('Choose category',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w700)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF2F4F7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('${selected.length}',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700)),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Done',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      TextField(
                        controller: _catSearchCtrl,
                        onChanged: (v) => setSB(() => _catQuery = v),
                        decoration: InputDecoration(
                          hintText: 'ค้นหาหมวดหมู่...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: const Color(0xFFF6F6F6),
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFE5E5EA)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (selected.isNotEmpty) ...[
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: selected
                              .map<Widget>((c) => _pillChip(
                                    text: c,
                                    onRemove: () {
                                      setSB(() => selected.remove(c));
                                      _categoriesNotifier.value =
                                          selected.toList();
                                      setState(() {
                                        _selectedCategories
                                          ..clear()
                                          ..addAll(selected);
                                      });
                                    },
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 10),
                      ],
                      ConstrainedBox(
                        constraints:
                            BoxConstraints(maxHeight: media.size.height * 0.45),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (ctx, i) {
                            final c = filtered[i];
                            final isOn = selected.contains(c);
                            return InkWell(
                              onTap: () async {
                                setSB(() {
                                  if (isOn) {
                                    selected.remove(c);
                                  } else {
                                    selected.add(c);
                                  }
                                });
                                _categoriesNotifier.value = selected.toList();
                                setState(() {
                                  _selectedCategories
                                    ..clear()
                                    ..addAll(selected);
                                });
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: const Color(0xFFE5E5EA)),
                                  color: isOn
                                      ? const Color(0xFFF5FFF8)
                                      : Colors.white,
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 14,
                                      backgroundColor: isOn
                                          ? const Color(0xFF0E4E3A)
                                          : const Color(0xFFEAEAEA),
                                      child: Icon(
                                        isOn
                                            ? Icons.check_rounded
                                            : Icons.category_outlined,
                                        size: 16,
                                        color: isOn
                                            ? Colors.white
                                            : Colors.black54,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(c,
                                          style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600)),
                                    ),
                                    const SizedBox(width: 8),
                                    AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 150),
                                      child: isOn
                                          ? const Icon(Icons.check_circle,
                                              color: Color(0xFF0E4E3A))
                                          : const Icon(
                                              Icons.radio_button_unchecked,
                                              color: Color(0xFFB9B9C3)),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _removeRole(String r) async {
    _rolesNotifier.value =
        List<String>.from(_rolesNotifier.value..remove(r));
    await ProfileApi.removeMyRole(r);
    setState(() => _rolesFut = ProfileApi.fetchMyRoles());
  }

  void _post() async {
    final content = _postController.text.trim();
    final categories = List<String>.from(_categoriesNotifier.value);
    final roles = List<String>.from(_rolesNotifier.value);
    final privacy = _isPublic ? 'Public' : 'Private';

    await ProfileApi.createPost(
      isPublic: _isPublic,
      content: content,
      roles: roles,
      categories: categories,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('โพสต์แบบ $privacy เรียบร้อย')),
    );

    _postController.clear();
    setState(() {
      _isPublic = true;
      _selectedCategories.clear();
      _categoriesNotifier.value = <String>[];
    });

    // ไม่มี AppShell แล้ว → แค่ปิดหน้านี้
    Navigator.maybePop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: Cancel | Public / Private | Post
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.maybePop(context),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF3B3B3B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Spacer(),
                  _scopeChip(
                    label: 'Public',
                    icon: Icons.public,
                    selected: _isPublic,
                    selectedBg: const Color(0xFF0E4E3A),
                    unselectedBg: const Color(0x1A204D3F),
                    light: false,
                    onTap: () => setState(() => _isPublic = true),
                  ),
                  const SizedBox(width: 12),
                  _scopeChip(
                    label: 'Private',
                    icon: Icons.lock_outline,
                    selected: !_isPublic,
                    selectedBg: const Color(0xFFDB2777),
                    unselectedBg: const Color(0xFFF2ECFF),
                    light: true,
                    onTap: () => setState(() => _isPublic = false),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _post,
                    child: const Text(
                      'Post',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF3B3B3B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Composer card with avatar + textfield
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFE9ECEB),
                  borderRadius: BorderRadius.circular(28),
                ),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleAvatar(
                      radius: 18,
                      backgroundImage: NetworkImage(
                        'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=200&auto=format&fit=crop',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _postController,
                        maxLines: 6,
                        minLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Typing....',
                          hintStyle: TextStyle(color: Color(0xFFB1A8A8)),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // Category section
              const _SectionHeader(text: 'Category :'),
              const SizedBox(height: 10),
              ValueListenableBuilder<List<String>>(
                valueListenable: _categoriesNotifier,
                builder: (context, cats, _) {
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ...cats.map((c) => _pillChip(
                            text: c,
                            onRemove: () {
                              final next = List<String>.from(cats)..remove(c);
                              _categoriesNotifier.value = next;
                              setState(() {
                                _selectedCategories
                                  ..clear()
                                  ..addAll(next);
                              });
                            },
                          )),
                      _addCircle(onTap: _openCategoryPicker),
                    ],
                  );
                },
              ),

              const SizedBox(height: 28),

              // Role section (from API)
              const _SectionHeader(text: 'Role :'),
              const SizedBox(height: 10),
              ValueListenableBuilder<List<String>>(
                valueListenable: _rolesNotifier,
                builder: (context, roles, _) {
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ...roles.map((r) => _pillChip(
                            text: r,
                            onRemove: () => _removeRole(r),
                          )),
                      _addCircle(onTap: _addRole),
                    ],
                  );
                },
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scopeChip({
    required String label,
    required IconData icon,
    required bool selected,
    required Color selectedBg,
    required Color unselectedBg,
    required bool light,
    required VoidCallback onTap,
  }) {
    final bg = selected ? selectedBg : unselectedBg;
    final fg = selected ? Colors.white : Colors.black87;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 8),
            Text(label,
                style:
                    TextStyle(color: fg, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _pillChip({required String text, required VoidCallback onRemove}) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFDDDCE2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close,
                size: 18, color: Colors.black87),
          ),
          const SizedBox(width: 8),
          Text(text,
              style: const TextStyle(
                  fontSize: 16, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _addCircle({required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFDDDCE2)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.add, size: 18, color: Colors.black87),
      ),
    );
  }

  Future<String?> _promptAdd(String title) async {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(hintText: 'พิมพ์${title.toLowerCase()}...'),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('ยกเลิก')),
          FilledButton(
              onPressed: () =>
                  Navigator.pop(ctx, ctrl.text.trim()),
              child: const Text('เพิ่ม')),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader({required this.text});
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: Color(0xFF492A07),
        letterSpacing: 0.2,
      ),
    );
  }
}
