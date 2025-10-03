import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const CreateEventApp());
}

class CreateEventApp extends StatelessWidget {
  const CreateEventApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Create Event Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        useMaterial3: true,
      ),
      home: const CreateEventPage(),
    );
  }
}

class CreateEventPage extends StatefulWidget {
  const CreateEventPage({super.key});

  @override
  State<CreateEventPage> createState() => _CreateEventPageState();
}

class _CreateEventPageState extends State<CreateEventPage> {
  final _formKey = GlobalKey<FormState>();

  // ---- Controllers (required / main fields) ----
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _category = ValueNotifier<String?>('Social'); // default
  final _role = ValueNotifier<String?>('student'); // default
  final _location = TextEditingController();
  final _imageUrl = TextEditingController();
  final _organizer = TextEditingController();
  final _capacity = TextEditingController(text: '400');
  final _joined = TextEditingController(text: '0'); // optional

  // DateTime pickers
  DateTime? _startTime;
  DateTime? _endTime;

  // Free toggle / Questionnaire toggle
  bool _createQuestionnaire = false;

  // For demo prefill
  @override
  void initState() {
    super.initState();
    _prefillExample(); // comment this out if you want empty form by default
  }

  void _prefillExample() {
    final now = DateTime.now();
    _title.text = 'Freshy Night ${now.year}';
    _description.text = 'Concert and activities for newcomers';
    _category.value = 'Social';
    _role.value = 'student';
    _location.text = 'Intharajantrasatit Stadium';
    _startTime = DateTime(now.year, 11, 6, 18);
    _endTime = DateTime(now.year, 11, 6, 22);
    _imageUrl.text = 'https://picsum.photos/seed/freshy-night/960/540';
    _organizer.text = 'KU Student Union';
    _joined.text = '120';
    _capacity.text = '400';
    _createQuestionnaire = true; // ให้เห็นตัวเลือกใน demo
    setState(() {});
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _category.dispose();
    _role.dispose();
    _location.dispose();
    _imageUrl.dispose();
    _organizer.dispose();
    _capacity.dispose();
    _joined.dispose();
    super.dispose();
  }

  // ---- Helpers ----
  String _fmtDT(DateTime? dt) {
    if (dt == null) return 'Not set';
    final d = DateFormat('EEE, d MMM yyyy • HH:mm');
    return d.format(dt);
  }

  Future<void> _pickDateTime({
    required bool isStart,
  }) async {
    final initial = isStart
        ? (_startTime ?? DateTime.now())
        : (_endTime ?? (_startTime?.add(const Duration(hours: 2)) ?? DateTime.now().add(const Duration(hours: 2))));
    final contextDate = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDate: initial,
    );
    if (contextDate == null) return;

    final contextTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (contextTime == null) return;

    final picked = DateTime(
      contextDate.year,
      contextDate.month,
      contextDate.day,
      contextTime.hour,
      contextTime.minute,
    );

    setState(() {
      if (isStart) {
        _startTime = picked;
        // Auto-adjust end if null or before start
        if (_endTime == null || _endTime!.isBefore(_startTime!)) {
          _endTime = _startTime!.add(const Duration(hours: 2));
        }
      } else {
        _endTime = picked;
      }
    });
  }

  bool _validateTimes() {
    if (_startTime == null || _endTime == null) return false;
    return _endTime!.isAfter(_startTime!);
  }

  int _parseInt(TextEditingController c, {int fallback = 0}) {
    return int.tryParse(c.text.trim()) ?? fallback;
  }

  // ---- Submit ----
  void _submit() {
    final validForm = _formKey.currentState?.validate() ?? false;
    final validTimes = _validateTimes();
    if (!validForm || !validTimes) {
      final msg = !validTimes ? 'กรุณาเลือกเวลาให้ถูกต้อง (End > Start)' : 'กรุณากรอกข้อมูลให้ครบถ้วน';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      return;
    }

    final now = DateTime.now();
    // Create the event map following your schema
    final event = <String, dynamic>{
      'id': 'e${now.millisecondsSinceEpoch}', // หรือจะให้ backend generate ก็ได้
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'category': _category.value,
      'role': _role.value,
      'location': _location.text.trim(),
      'startTime': _startTime!.toIso8601String(),
      'endTime': _endTime!.toIso8601String(),
      'imageUrl': _imageUrl.text.trim(),
      'organizer': _organizer.text.trim(),
      'joined': _parseInt(_joined),
      'capacity': _parseInt(_capacity, fallback: 0),
      // Extra flag for questionnaire
      'willCreateQuestionnaire': _createQuestionnaire,
    };

    // สำหรับเดโม: โชว์ผลลัพธ์แทนการยิง API
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Event JSON (Preview)'),
        content: SingleChildScrollView(
          child: SelectableText(_prettyJson(event)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );

    // ที่โปรดักชัน: ส่ง event ไป backend ของคุณ
    // await http.post(Uri.parse('$BASE/events'), body: jsonEncode(event), headers: {...});
  }

  String _prettyJson(Map<String, dynamic> map) {
    // ไม่ import dart:convert เพื่อให้ไฟล์นี้ self-contained แบบง่ายๆ
    // (หากต้องการจริงๆ แนะนำใช้ jsonEncode + JsonEncoder.withIndent)
    final buf = StringBuffer();
    buf.writeln('{');
    final keys = map.keys.toList();
    for (var i = 0; i < keys.length; i++) {
      final k = keys[i];
      final v = map[k];
      final isString = v is String;
      final val = isString ? '"${v.replaceAll('"', '\\"')}"' : v.toString();
      buf.writeln('  "$k": $val${i == keys.length - 1 ? '' : ','}');
    }
    buf.writeln('}');
    return buf.toString();
  }

  // ---- UI ----
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Event / สร้างอีเวนต์'),
        actions: [
          IconButton(
            tooltip: 'ใช้ค่านี้เป็นตัวอย่าง (Prefill)',
            onPressed: _prefillExample,
            icon: const Icon(Icons.auto_fix_high),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _sectionTitle('Basic Info / ข้อมูลหลัก'),
              _textField(_title, 'Title / ชื่ออีเวนต์ *', 'Freshy Night 2025', required: true),
              _textField(_description, 'Description / คำอธิบาย *', 'Concert and activities...', required: true, maxLines: 3),
              const SizedBox(height: 8),
              _dropdownField(
                label: 'Category *',
                notifier: _category,
                items: const ['Social', 'Academic', 'Sports', 'Cultural', 'Other'],
              ),
              _dropdownField(
                label: 'Role / บทบาทเป้าหมาย *',
                notifier: _role,
                items: const ['student', 'teacher', 'staff', 'alumni'],
              ),
              _textField(_location, 'Location / สถานที่ *', 'Intharajantrasatit Stadium', required: true),
              _textField(_organizer, 'Organizer / ผู้จัด *', 'KU Student Union', required: true),

              const SizedBox(height: 16),
              _sectionTitle('Time / เวลา'),
              _timeRow(
                'Start Time *',
                _fmtDT(_startTime),
                onTap: () => _pickDateTime(isStart: true),
              ),
              const SizedBox(height: 8),
              _timeRow(
                'End Time *',
                _fmtDT(_endTime),
                onTap: () => _pickDateTime(isStart: false),
              ),

              const SizedBox(height: 16),
              _sectionTitle('Media & Access / สื่อและการเข้าร่วม'),
              _textField(_imageUrl, 'Image URL *', 'https://...', required: true),
              _numberField(_capacity, 'Capacity / ความจุ *', hint: '400', required: true),

              const SizedBox(height: 16),
              _sectionTitle('Questionnaire / แบบสอบถาม'),
              // แค่หัวข้อ + Toggle ตามที่ขอ
              SwitchListTile(
                title: const Text('ต้องการสร้างแบบสอบถามสำหรับงานนี้หรือไม่?'),
                subtitle: const Text('Will you create a questionnaire for this event?'),
                value: _createQuestionnaire,
                onChanged: (v) => setState(() => _createQuestionnaire = v),
                contentPadding: EdgeInsets.zero,
              ),

              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.check_circle),
                label: const Text('Create Event / สร้างอีเวนต์'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---- UI helpers ----
  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    );
  }

  Widget _textField(
    TextEditingController c,
    String label,
    String hint, {
    bool required = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        validator: required
            ? (v) {
                if ((v ?? '').trim().isEmpty) return 'จำเป็นต้องกรอก $label';
                return null;
              }
            : null,
      ),
    );
  }

  Widget _numberField(
    TextEditingController c,
    String label, {
    String? hint,
    bool required = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
        keyboardType: TextInputType.number,
        validator: (v) {
          if (required && (v ?? '').trim().isEmpty) return 'จำเป็นต้องกรอก $label';
          if ((v ?? '').trim().isEmpty) return null;
          final n = int.tryParse(v!.trim());
          if (n == null || n < 0) return 'กรอกตัวเลขที่ถูกต้อง';
          return null;
        },
      ),
    );
  }

  Widget _dropdownField({
    required String label,
    required ValueNotifier<String?> notifier,
    required List<String> items,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ValueListenableBuilder<String?>(
        valueListenable: notifier,
        builder: (_, val, __) {
          return InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: val,
                isExpanded: true,
                items: items
                    .map((e) => DropdownMenuItem<String>(
                          value: e,
                          child: Text(e),
                        ))
                    .toList(),
                onChanged: (v) => notifier.value = v,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _timeRow(String label, String value, {required VoidCallback onTap}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        TextButton.icon(
          onPressed: onTap,
          icon: const Icon(Icons.calendar_today),
          label: Text(value),
        ),
      ],
    );
  }
}
