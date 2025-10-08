// create_event_page.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

void main() => runApp(const CreateEventApp());

class CreateEventApp extends StatelessWidget {
  const CreateEventApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Create Event',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF7F7F9),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF4D96),
          brightness: Brightness.light,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            borderSide: BorderSide(color: Color(0xFFFF4D96)),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        ),
      ),
      home: const CreateEventPage(),
    );
  }
}

/* ---------- Model ---------- */
class DayPlan {
  DateTime date;
  TimeOfDay start;
  TimeOfDay end;
  String location;
  String note;
  bool sameAsDay1;

  DayPlan({
    required this.date,
    required this.start,
    required this.end,
    this.location = '',
    this.note = '',
    this.sameAsDay1 = false,
  });

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'startTime': DateTime(date.year, date.month, date.day, start.hour, start.minute).toIso8601String(),
        'endTime': DateTime(date.year, date.month, date.day, end.hour, end.minute).toIso8601String(),
        'location': location,
        'note': note,
        'sameAsDay1': sameAsDay1,
      };
}

/* ---------- Page ---------- */
class CreateEventPage extends StatefulWidget {
  const CreateEventPage({super.key});
  @override
  State<CreateEventPage> createState() => _CreateEventPageState();
}

class _CreateEventPageState extends State<CreateEventPage> {
  final _formKey = GlobalKey<FormState>();

  // Basics
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _organizer = TextEditingController();
  final _capacity = TextEditingController(text: '200'); // Max Registrants

  // Categories (multi)
  final List<String> _allCats = const [
    'Academic','Career','Social','Sports','Cultural','Campus','Other'
  ];
  final Set<String> _selectedCats = {};

  // Roles (multi) — NEW
  final List<String> _allRoles = const [
    'Student','Teacher','Staff','Alumni','Guest'
  ];
  final Set<String> _selectedRoles = {};

  // Cover photo (16:9 เหมือน event_detail_page)
  final ImagePicker _picker = ImagePicker();
  Uint8List? _coverBytes;

  // Days
  final List<DayPlan> _days = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _name.text = 'Open House ${now.year + 1}';
    _description.text = 'Campus tour and activities';
    _organizer.text = 'KU PR';
    _selectedCats.add('Campus');
    _selectedRoles.add('Student'); // ค่าเริ่มต้นอย่างน้อย 1 role
    _days.add(DayPlan(
      date: DateTime(now.year + 1, 1, 15),
      start: const TimeOfDay(hour: 11, minute: 0),
      end: const TimeOfDay(hour: 15, minute: 0),
      location: 'Sports Center',
      note: 'Registration desk at the left entrance.',
    ));
  }

  // ---- Utils (no intl) ----
  String _fmtDate(DateTime d) =>
      '${['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][d.weekday - 1]}, ${d.day} '
      '${['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][d.month - 1]}, ${d.year}';
  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  int _toInt(String s, {int fallback = 0}) => int.tryParse(s.trim()) ?? fallback;

  // ---- Cover picker ----
  Future<void> _pickCover() async {
    final x = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    setState(() => _coverBytes = bytes);
  }

  // ---- Date/Time pickers ----
  Future<void> _pickDate(int i) async {
    final picked = await showDatePicker(
      context: context, firstDate: DateTime(2020), lastDate: DateTime(2100), initialDate: _days[i].date);
    if (picked != null) setState(() => _days[i].date = picked);
  }

  Future<void> _pickTime(int i, {required bool start}) async {
    final t = await showTimePicker(context: context, initialTime: start ? _days[i].start : _days[i].end);
    if (t != null) setState(() => start ? _days[i].start = t : _days[i].end = t);
  }

  // ---- Category picker ----
  Future<void> _openCategoryPicker() async {
    final temp = _selectedCats.toSet();
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _multiSelectSheet(
        title: 'Select Categories',
        options: _allCats,
        initial: temp,
        onDone: (result) => setState(() {
          _selectedCats
            ..clear()
            ..addAll(result);
        }),
      ),
    );
  }

  // ---- Role picker (เหมือน category) ----
  Future<void> _openRolePicker() async {
    final temp = _selectedRoles.toSet();
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _multiSelectSheet(
        title: 'Who can register?',
        subtitle: 'Select one or more roles',
        options: _allRoles,
        initial: temp,
        onDone: (result) => setState(() {
          _selectedRoles
            ..clear()
            ..addAll(result);
        }),
      ),
    );
  }

  // ---- Generic multi-select bottom sheet ----
  Widget _multiSelectSheet({
    required String title,
    String? subtitle,
    required List<String> options,
    required Set<String> initial,
    required ValueChanged<Set<String>> onDone,
  }) {
    final temp = initial.toSet();
    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16,
        bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
        top: 8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: Colors.black54)),
          ],
          const SizedBox(height: 8),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: options.map((opt) {
                final sel = temp.contains(opt);
                return CheckboxListTile(
                  value: sel,
                  onChanged: (v) => setState(() => v! ? temp.add(opt) : temp.remove(opt)),
                  title: Text(opt),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel'))),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    onDone(temp);
                    Navigator.pop(context);
                  },
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---- Questionnaire nav (navigate เปล่า ๆ; รอคุณสร้างไฟล์ .dart และ route) ----
  void _goQuestionnaire() {
    try {
      Navigator.of(context).pushNamed('/questionnaire');
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('TODO: add route /questionnaire และไฟล์หน้าแบบสอบถาม')),
      );
    }
  }

  // ---- Submit ----
  void _submit() {
    // ต้องกรอกครบทุกช่อง ยกเว้น date/time ต้องมี >= 1 วัน
    String? err;
    if (_name.text.trim().isEmpty) err ??= 'Please enter Event Name';
    if (_description.text.trim().isEmpty) err ??= 'Please enter Event Description';
    if (_organizer.text.trim().isEmpty) err ??= 'Please enter Organizer';
    if (_selectedCats.isEmpty) err ??= 'Please select at least one Category';
    if (_selectedRoles.isEmpty) err ??= 'Please select at least one Role';
    if (_capacity.text.trim().isEmpty || int.tryParse(_capacity.text.trim()) == null) {
      err ??= 'Please provide a valid number for Max Registrants';
    }
    if (_days.isEmpty) err ??= 'Please add at least one day';

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }

    // กระจายค่า Same as Day 1
    final first = _days.first;
    for (var i = 1; i < _days.length; i++) {
      final d = _days[i];
      if (d.sameAsDay1) {
        d.location = first.location;
        d.note = first.note;
        d.start = first.start;
        d.end = first.end;
      }
    }

    final payload = {
      'id': 'e${DateTime.now().millisecondsSinceEpoch}',
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'categories': _selectedCats.toList(),
      'allowedRoles': _selectedRoles.toList(), // NEW
      'organizer': _organizer.text.trim(),
      'maxRegistrants': _toInt(_capacity.text),
      'thumbnailProvided': _coverBytes != null,
      'days': _days.map((e) => e.toJson()).toList(),
    };

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Event JSON (Preview)'),
        content: SingleChildScrollView(child: SelectableText(_prettyJson(payload))),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }

  // ---- UI ----
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Event'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0.5,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          children: [
            // Add Photos
            _titleRow('Add Photos', Icons.photo_library_outlined, const Color(0xFFFF4D96)),
            const SizedBox(height: 8),
            _coverPickerBox(),
            const SizedBox(height: 16),

            // Event Name
            _titleRow('Event Name', Icons.badge_outlined, const Color(0xFF7C4DFF)),
            const SizedBox(height: 8),
            TextFormField(controller: _name, decoration: const InputDecoration(hintText: 'e.g. Tech Event')),
            const SizedBox(height: 16),

            // Event Description
            _titleRow('Event Description', Icons.description_outlined, const Color(0xFF43A047)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _description,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Describe your event...'),
            ),
            const SizedBox(height: 16),

            // Categories
            _titleRow('Categories', Icons.category_outlined, const Color(0xFF00BCD4)),
            const SizedBox(height: 8),
            if (_selectedCats.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: -4,
                children: _selectedCats
                    .map((c) => Chip(
                          label: Text(c),
                          onDeleted: () => setState(() => _selectedCats.remove(c)),
                        ))
                    .toList(),
              ),
            if (_selectedCats.isNotEmpty) const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _openCategoryPicker,
                icon: const Icon(Icons.add),
                label: const Text('Add category'),
              ),
            ),
            const SizedBox(height: 16),

            // Roles (NEW)
            _titleRow('Who can register?', Icons.verified_user_outlined, const Color(0xFF9C27B0)),
            const SizedBox(height: 8),
            if (_selectedRoles.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: -4,
                children: _selectedRoles
                    .map((r) => Chip(
                          label: Text(r),
                          onDeleted: () => setState(() => _selectedRoles.remove(r)),
                        ))
                    .toList(),
              ),
            if (_selectedRoles.isNotEmpty) const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _openRolePicker,
                icon: const Icon(Icons.add),
                label: const Text('Add role'),
              ),
            ),
            const SizedBox(height: 16),

            // Organizer
            _titleRow('Organizer', Icons.apartment_outlined, const Color(0xFFFF9800)),
            const SizedBox(height: 8),
            TextFormField(controller: _organizer, decoration: const InputDecoration(hintText: 'Organizer / Host')),
            const SizedBox(height: 16),

            // Max Registrants
            _titleRow('Max Registrants', Icons.people_alt_outlined, const Color(0xFF4FC3F7)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _capacity,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'Number of people that can register'),
            ),
            const SizedBox(height: 16),

            // Date & Time
            _titleRow('Date & Time', Icons.event_outlined, const Color(0xFF8BC34A)),
            const SizedBox(height: 8),
            _dateTimeSection(),

            const SizedBox(height: 16),
            _titleRow('Questionnaire', Icons.ballot_outlined, const Color(0xFF9C27B0)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _goQuestionnaire, // navigate เปล่า ๆ
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Create questionnaire for this event'),
            ),
            const SizedBox(height: 20),

            // Footer buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _cancelDialog,
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Create Event'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /* --- UI Pieces --- */
  Widget _titleRow(String text, IconData icon, Color color) {
    return Row(
      children: [
        Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
        Icon(icon, color: color),
      ],
    );
  }

  // กล่องเลือกรูป 16:9 ตรงกลางมี icon image + ปุ่ม "+ Add Photo" มุมขวาล่าง
  Widget _coverPickerBox() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(10),
      child: Stack(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9, // เท่ากับใน event_detail_page.dart
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: GestureDetector(
                onTap: _pickCover,
                child: Container(
                  color: const Color(0xFFF8F3F7),
                  child: _coverBytes == null
                      ? const Center(
                          child: Icon(Icons.image_outlined, size: 56, color: Colors.black26),
                        )
                      : Image.memory(_coverBytes!, fit: BoxFit.cover),
                ),
              ),
            ),
          ),
          Positioned(
            right: 10,
            bottom: 10,
            child: ElevatedButton.icon(
              onPressed: _pickCover,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFFFF4D96),
                elevation: 2,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Photo', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateTimeSection() {
    final children = <Widget>[];
    for (var i = 0; i < _days.length; i++) {
      children.add(_dayCard(i));
      children.add(const SizedBox(height: 8));
    }
    children.add(
      Align(
        alignment: Alignment.centerRight,
        child: OutlinedButton.icon(
          onPressed: _addDay,
          icon: const Icon(Icons.add),
          label: const Text('Add day'),
        ),
      ),
    );
    return Column(children: children);
  }

  Widget _dayCard(int i) {
    final d = _days[i];
    final disabled = i > 0 && d.sameAsDay1;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text('Day ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800)),
            const Spacer(),
            if (i > 0)
              Row(
                children: [
                  const Text('Same as Day 1', style: TextStyle(fontSize: 12)),
                  Switch(value: d.sameAsDay1, onChanged: (v) => setState(() => d.sameAsDay1 = v)),
                ],
              ),
            if (_days.length > 1)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => setState(() => _days.removeAt(i)),
              ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: _ghostButton(
                onTap: () => _pickDate(i),
                child: Row(children: [
                  const Icon(Icons.calendar_today_rounded, size: 18),
                  const SizedBox(width: 8),
                  Text(_fmtDate(d.date)),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: _ghostButton(
                onTap: () => _pickTime(i, start: true),
                child: Row(children: [
                  const Icon(Icons.access_time_filled_rounded, size: 18),
                  const SizedBox(width: 8),
                  Text('Start: ${_fmtTime(d.start)}'),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ghostButton(
                onTap: () => _pickTime(i, start: false),
                child: Row(children: [
                  const Icon(Icons.schedule_rounded, size: 18),
                  const SizedBox(width: 8),
                  Text('End: ${_fmtTime(d.end)}'),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Opacity(
            opacity: disabled ? 0.5 : 1,
            child: IgnorePointer(
              ignoring: disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _titleRow('Location', Icons.location_on_outlined, const Color(0xFFEC407A)),
                  const SizedBox(height: 6),
                  TextField(
                    decoration: const InputDecoration(hintText: 'Add location'),
                    controller: TextEditingController(text: d.location)
                      ..selection = TextSelection.collapsed(offset: d.location.length),
                    onChanged: (v) => d.location = v,
                  ),
                  const SizedBox(height: 10),
                  _titleRow('Notes', Icons.sticky_note_2_outlined, const Color(0xFF26A69A)),
                  const SizedBox(height: 6),
                  TextField(
                    maxLines: 3,
                    decoration: const InputDecoration(hintText: 'Additional notes'),
                    controller: TextEditingController(text: d.note)
                      ..selection = TextSelection.collapsed(offset: d.note.length),
                    onChanged: (v) => d.note = v,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _addDay() {
    final now = DateTime.now();
    setState(() {
      _days.add(DayPlan(
        date: DateTime(now.year, now.month, now.day),
        start: const TimeOfDay(hour: 9, minute: 0),
        end: const TimeOfDay(hour: 10, minute: 0),
      ));
    });
  }

  Widget _ghostButton({required Widget child, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: child,
      ),
    );
  }

  void _cancelDialog() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel'),
        content: const Text('Discard all changes?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes')),
        ],
      ),
    );
    if (ok == true) Navigator.pop(context);
  }

  String _prettyJson(Map<String, dynamic> map, [int indent = 2]) {
    final sp = ' ' * indent;
    String enc(dynamic v, int lv) {
      if (v is Map) {
        final ks = v.keys.toList();
        final b = StringBuffer()..writeln('{');
        for (var i = 0; i < ks.length; i++) {
          final k = ks[i];
          b.write('${sp * (lv + 1)}"$k": ${enc(v[k], lv + 1)}');
          if (i != ks.length - 1) b.writeln(',');
        }
        b.writeln();
        b.write('${sp * lv}}');
        return b.toString();
      } else if (v is List) {
        final b = StringBuffer()..writeln('[');
        for (var i = 0; i < v.length; i++) {
          b.write('${sp * (lv + 1)}${enc(v[i], lv + 1)}');
          if (i != v.length - 1) b.writeln(',');
        }
        b.writeln();
        b.write('${sp * lv}]');
        return b.toString();
      } else if (v is String) {
        return '"${v.replaceAll('"', '\\"')}"';
      } else {
        return v.toString();
      }
    }
    return enc(map, 0);
  }
}
