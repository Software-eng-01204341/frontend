// lib/components/filter_sheet.dart
import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'app_colors.dart';
import '../services/auth_service.dart'; // ใช้ baseUrl + headers ของโปรเจกต์

/* ─────────── Debug ─────────── */
const bool _DBG = true;
void _d(Object? o) { if (_DBG) debugPrint('[FilterSheet] $o'); }

/* ─────────── Models ─────────── */
class OptionItem {
  final String id;    // ex: org_path หรือ category short_name
  final String label; // ex: display name
  const OptionItem(this.id, this.label);
}

class FilterData {
  final List<OptionItem> faculties;                 // /faculty/<fac>
  final List<OptionItem> clubs;                     // โหนดทั้งหมดใต้ /club หรือ /clubs
  final List<OptionItem> categories;                // id = short_name, label = category_name
  final Map<String, List<OptionItem>> departmentsByFaculty; // facultyPath -> descendants

  const FilterData({
    required this.faculties,
    required this.clubs,
    required this.categories,
    required this.departmentsByFaculty,
  });
}

/* ─────────── Result ─────────── */
class FilterSheetResult {
  final Set<String> facultyIds;
  final Set<String> clubIds;
  final Set<String> categoryIds;    // short_name
  final Set<String> departmentIds;

  Set<String> get rolesIds {
    final out = <String>{};
    for (final f in facultyIds) { if (f.isNotEmpty) out.add('$f/*'); }
    for (final c in clubIds)    { if (c.isNotEmpty) out.add('$c/*'); }
    for (final d in departmentIds) { if (d.isNotEmpty) out.add(d); }
    return out;
  }

  const FilterSheetResult({
    this.facultyIds = const <String>{},
    this.clubIds = const <String>{},
    this.categoryIds = const <String>{},
    this.departmentIds = const <String>{},
  });

  @override
  String toString() => 'FilterSheetResult(faculty=$facultyIds, dept=$departmentIds, clubs=$clubIds, cat=$categoryIds, roles=$rolesIds)';
}

/* ─────────── Tabs ─────────── */
enum _TabId { roles, category }

/* ─────────── Bottom Sheet ─────────── */
class FilterBottomSheet extends StatefulWidget {
  final Future<FilterData> Function() loadFilters;
  final FilterSheetResult initial;

  const FilterBottomSheet({
    super.key,
    required this.loadFilters,
    this.initial = const FilterSheetResult(),
  });

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  _TabId _tab = _TabId.roles;

  // dropdown open state
  bool _openFaculty = true;
  bool _openClubs = true;

  // selections
  late Set<String> _facultySel, _clubSel, _categorySel, _deptSel;
  final Map<String, bool> _deptOpenByFaculty = {};

  // search
  final _searchCtl = TextEditingController();
  String _query = '';

  // data future
  late Future<FilterData> _filtersFuture;

  @override
  void initState() {
    super.initState();
    _facultySel = {...widget.initial.facultyIds};
    _clubSel = {...widget.initial.clubIds};
    _categorySel = {...widget.initial.categoryIds};
    _deptSel = {...widget.initial.departmentIds};

    _filtersFuture = widget.loadFilters().then((d) {
      for (final f in d.faculties) {
        _deptOpenByFaculty.putIfAbsent(f.id, () => false);
      }
      return d;
    });

    _searchCtl.addListener(() => setState(() => _query = _searchCtl.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      builder: (context, controller) {
        return FutureBuilder<FilterData>(
          future: _filtersFuture,
          builder: (context, snap) {
            Widget child;
            if (snap.connectionState == ConnectionState.waiting) {
              child = const Center(child: CircularProgressIndicator());
            } else if (snap.hasError || !snap.hasData) {
              child = Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Failed to load: ${snap.error}', style: const TextStyle(color: Colors.red)),
                ),
              );
            } else {
              final data = snap.data!;
              child = Column(
                children: [
                  const SizedBox(height: 8),
                  _grabber(),
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Filters',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.sage),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _segmentedTabs(),
                  const SizedBox(height: 8),
                  _searchBar(),
                  const Divider(height: 1),
                  Expanded(child: (_tab == _TabId.roles) ? _rolesPanel(data) : _categoryPanel(data)),
                  _bottomButtons(),
                ],
              );
            }
            return Material(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: child,
            );
          },
        );
      },
    );
  }

  /* ─────────── UI helpers ─────────── */
  Widget _grabber() => Container(
        width: 40, height: 4,
        decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(2)),
      );

  Widget _segmentedTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        height: 44,
        child: Container(
          decoration: BoxDecoration(color: const Color(0xFFF4F4F6), borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              _segBtn('Roles', selected: _tab == _TabId.roles, onTap: () => setState(() => _tab = _TabId.roles)),
              _segBtn('Category', selected: _tab == _TabId.category, onTap: () => setState(() => _tab = _TabId.category)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _segBtn(String text, {required bool selected, required VoidCallback onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: selected ? const [BoxShadow(blurRadius: 10, color: Color(0x14000000), offset: Offset(0, 3))] : null,
          ),
          alignment: Alignment.center,
          child: Text(text, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? AppColors.sage : Colors.black87)),
        ),
      ),
    );
  }

  Widget _searchBar({
    double height = 40, double radius = 60, double fontSize = 15,
    EdgeInsets margin = const EdgeInsets.fromLTRB(12, 6, 12, 8),
  }) {
    return Padding(
      padding: margin,
      child: SizedBox(
        height: height,
        child: TextField(
          controller: _searchCtl, textAlignVertical: TextAlignVertical.center,
          style: TextStyle(fontSize: fontSize),
          decoration: InputDecoration(
            hintText: 'Search…', isDense: true, filled: true, fillColor: const Color(0xFFF7F7F7),
            prefixIcon: const Icon(Icons.search),
            prefixIconConstraints: BoxConstraints(minWidth: height, minHeight: height),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(radius), borderSide: BorderSide.none),
          ),
        ),
      ),
    );
  }

  /* ─────────── Panels ─────────── */
  Widget _rolesPanel(FilterData data) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      children: [
        _roleCard(
          color: Colors.teal, icon: Icons.school, title: 'Faculty',
          open: _openFaculty, onToggle: () => setState(() => _openFaculty = !_openFaculty),
          child: _facultyContent(data),
        ),
        _roleCard(
          color: Colors.indigo, icon: Icons.groups, title: 'Clubs',
          open: _openClubs, onToggle: () => setState(() => _openClubs = !_openClubs),
          child: _clubsContent(data),
        ),
      ],
    );
  }

  Widget _categoryPanel(FilterData data) {
    final items = _filtered(data.categories);
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: [
        Wrap(
          spacing: 8, runSpacing: 10,
          children: items.map((o) => _pill(
            o, _categorySel.contains(o.id), const Color.fromARGB(255, 64, 80, 107),
            onTap: () => setState(() => _categorySel.contains(o.id) ? _categorySel.remove(o.id) : _categorySel.add(o.id)),
          )).toList(),
        ),
      ],
    );
  }

  /* ─────────── Role card ─────────── */
  Widget _roleCard({
    required Color color, required IconData icon, required String title,
    required bool open, required VoidCallback onToggle, required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(blurRadius: 12, color: Color(0x14000000), offset: Offset(0, 4))],
        border: Border.all(color: const Color(0xFFEAEAEA)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(color: color.withOpacity(.12), shape: BoxShape.circle),
                    alignment: Alignment.center, child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('', style: TextStyle(fontSize: 0, fontWeight: FontWeight.w700))),
                  Expanded(flex: 100, child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                  Icon(open ? Icons.expand_less : Icons.expand_more, color: Colors.black54),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 160),
            crossFadeState: open ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            firstChild: Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: child),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  // Faculty content
  Widget _facultyContent(FilterData data) {
    if (_query.isNotEmpty) {
      final List<OptionItem> result = [];
      for (final f in data.faculties) {
        final depts = data.departmentsByFaculty[f.id] ?? const <OptionItem>[];
        final facMatch = _matches(f.label);
        final anyDeptMatch = depts.any((d) => _matches(d.label));
        if (facMatch || anyDeptMatch) result.add(f);
      }
      return Column(children: result.map((f) => _facultyBlock(data, f)).toList());
    }
    return Column(children: data.faculties.map((f) => _facultyBlock(data, f)).toList());
  }

  Widget _facultyBlock(FilterData data, OptionItem faculty) {
    final fid = faculty.id;
    final selected = _facultySel.contains(fid);

    final List<OptionItem> allDepts = data.departmentsByFaculty[fid] ?? const <OptionItem>[];
    final bool hasDepts = allDepts.isNotEmpty;

    final bool openDept = _deptOpenByFaculty[fid] ?? false;
    final bool anyDeptMatchWhenSearching = _query.isNotEmpty && allDepts.any((d) => _matches(d.label));
    final bool showDeptArea = hasDepts && (openDept || anyDeptMatchWhenSearching);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: const Color(0xFFF9FAFB), borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFECECEC))),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            leading: Checkbox(
              value: selected,
              onChanged: (_) => setState(() {
                if (selected) {
                  _facultySel.remove(fid);
                  if (hasDepts) _deptSel.removeAll(allDepts.map((e) => e.id));
                } else {
                  _facultySel.add(fid);
                  if (hasDepts) _deptSel.addAll(allDepts.map((e) => e.id));
                }
              }),
              activeColor: Colors.teal, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            title: Text(faculty.label, style: TextStyle(fontWeight: FontWeight.w600, color: selected ? Colors.teal : Colors.black87)),
            trailing: hasDepts
                ? IconButton(icon: Icon(openDept ? Icons.expand_less : Icons.expand_more), onPressed: () => setState(() => _deptOpenByFaculty[fid] = !openDept))
                : const SizedBox.shrink(),
            onTap: () => setState(() {
              if (selected) {
                _facultySel.remove(fid);
                if (hasDepts) _deptSel.removeAll(allDepts.map((e) => e.id));
              } else {
                _facultySel.add(fid);
                if (hasDepts) _deptSel.addAll(allDepts.map((e) => e.id));
              }
            }),
          ),
          if (showDeptArea) _deptList(data, fid),
        ],
      ),
    );
  }

  Widget _deptList(FilterData data, String fid) {
    final allDepts = data.departmentsByFaculty[fid] ?? const <OptionItem>[];
    final List<OptionItem> depts = _query.isEmpty ? allDepts : allDepts.where((d) => _matches(d.label)).toList();

    if (allDepts.isEmpty) return const SizedBox.shrink();

    if (_query.isNotEmpty && depts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Align(alignment: Alignment.centerLeft, child: Text('No departments match your search', style: TextStyle(color: Colors.black54))),
      );
    }

    final Set<String> allIds = allDepts.map((e) => e.id).toSet();
    final bool allSelected = allIds.isNotEmpty && allIds.every(_deptSel.contains);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() {
              if (allSelected) {
                _deptSel.removeAll(allIds);
                _facultySel.remove(fid);
              } else {
                _deptSel.addAll(allIds);
                _facultySel.add(fid);
              }
            }),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: allSelected ? Colors.teal.withOpacity(.8) : const Color(0xFFF0F0F0), borderRadius: BorderRadius.circular(999)),
              child: Text(allSelected ? 'Unselect all' : 'Select all', style: TextStyle(color: allSelected ? Colors.white : Colors.black87)),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8, runSpacing: 10,
            children: depts.map((o) => _pill(o, _deptSel.contains(o.id), Colors.teal.shade700, onTap: () {
              setState(() {
                if (_deptSel.contains(o.id)) {
                  _deptSel.remove(o.id);
                } else {
                  _deptSel.add(o.id);
                }
                final bool nowAllSelected = allIds.isNotEmpty && allIds.every(_deptSel.contains);
                if (nowAllSelected) {
                  _facultySel.add(fid);
                } else {
                  _facultySel.remove(fid);
                }
              });
            })).toList(),
          ),
        ],
      ),
    );
  }

  /* ─────────── Clubs (ALL descendants) ─────────── */
  Widget _clubsContent(FilterData data) {
    final items = _filtered(data.clubs); // clubs รวมทุกระดับแล้ว
    return Wrap(
      spacing: 8, runSpacing: 10,
      children: items.map((o) => _pill(o, _clubSel.contains(o.id), Colors.indigo, onTap: () {
        setState(() => _clubSel.contains(o.id) ? _clubSel.remove(o.id) : _clubSel.add(o.id));
      })).toList(),
    );
  }

  /* ─────────── Pill ─────────── */
  Widget _pill(OptionItem o, bool selected, Color color, {required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(999),
      child: Animated
