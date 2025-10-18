//lib\components\filter_sheet.dart
import 'package:flutter/material.dart';
import 'app_colors.dart'; 

/* ─────────── Models ─────────── */
class OptionItem {
  final String id;
  final String label;
  const OptionItem(this.id, this.label);
}

class FilterData {
  final List<OptionItem> faculties;                 // faculty list
  final List<OptionItem> clubs;                     // club list
  final List<OptionItem> categories;                // category list
  final List<OptionItem> roles;                     // other roles
  final Map<String, List<OptionItem>> departmentsByFaculty; // facultyId -> departments

  FilterData({
    required this.faculties,
    required this.clubs,
    required this.categories,
    required this.roles,
    Map<String, List<OptionItem>>? departmentsByFaculty,
  }) : departmentsByFaculty = departmentsByFaculty ?? {};
}

/* ─────────── Result ─────────── */
class FilterSheetResult {
  final Set<String> facultyIds;
  final Set<String> clubIds;
  final Set<String> categoryIds;
  final Set<String> departmentIds;
  final Set<String> rolesIds;

  const FilterSheetResult({
    this.facultyIds = const <String>{},
    this.clubIds = const <String>{},
    this.categoryIds = const <String>{},
    this.departmentIds = const <String>{},
    this.rolesIds = const <String>{},
  });

  @override
  String toString() {
    return 'FilterSheetResult(faculty=$facultyIds, dept=$departmentIds, clubs=$clubIds, cat=$categoryIds, roles=$rolesIds)';
  }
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
  _TabId _tab = _TabId.roles; // current tab

  // dropdown open state
  bool _openFaculty = false;
  bool _openClubs = false;
  bool _openOthers = false;

  // selections
  late Set<String> _facultySel, _clubSel, _categorySel, _rolesSel, _deptSel;
  final Map<String, bool> _deptOpenByFaculty = {};

  // expand state for long lists
  final bool _expandClubs = false;
  final bool _expandCategories = false;
  final bool _expandRolesOthers = false;
  static const int _showLimit = 10;

  // data future
  late Future<FilterData> _filtersFuture;

  // search
  final _searchCtl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _facultySel = {...widget.initial.facultyIds};
    _clubSel = {...widget.initial.clubIds};
    _categorySel = {...widget.initial.categoryIds};
    _deptSel = {...widget.initial.departmentIds};
    _rolesSel = {...widget.initial.rolesIds};

    _filtersFuture = widget.loadFilters().then((d) {
      for (final f in d.faculties) {
        _deptOpenByFaculty.putIfAbsent(f.id, () => false);
      }
      return d;
    });

    _searchCtl.addListener(() {
      setState(() => _query = _searchCtl.text.trim());
    });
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
              child = const Center(child: Text('Failed to load'));
            } else {
              final data = snap.data!;
              child = Column(
                children: [
                  const SizedBox(height: 8),
                  _grabber(),
                  const SizedBox(height: 8),

                  // top-left text
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Filters',
                          style: TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.sage)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  _segmentedTabs(),
                  const SizedBox(height: 8),
                  _searchBar(),
                  const Divider(height: 1),

                  Expanded(
                    child: (_tab == _TabId.roles)
                        ? _rolesPanel(data)
                        : _categoryPanel(data),
                  ),
                  _bottomButtons(),
                ],
              );
            }
            return Material(
              color: Colors.white,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: child,
            );
          },
        );
      },
    );
  }

  /* ─────────── UI helpers ─────────── */
  Widget _grabber() => Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(2),
        ),
      );

  Widget _segmentedTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        height: 44,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF4F4F6),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              _segBtn('Roles',
                  selected: _tab == _TabId.roles,
                  onTap: () => setState(() => _tab = _TabId.roles)),
              _segBtn('Category',
                  selected: _tab == _TabId.category,
                  onTap: () => setState(() => _tab = _TabId.category)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _segBtn(String text,
      {required bool selected, required VoidCallback onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: selected
                ? const [
                    BoxShadow(
                        blurRadius: 10,
                        color: Color(0x14000000),
                        offset: Offset(0, 3))
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.sage : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  // Drop-in replacement: configurable search bar size
  Widget _searchBar({
    double height = 40,      // overall height
    double radius = 60,      // corner radius
    double fontSize = 15,    // text size
    EdgeInsets margin = const EdgeInsets.fromLTRB(12, 6, 12, 8),
  }) {
    return Padding(
      padding: margin,
      child: SizedBox(
        height: height, // <-- controls the outer height
        child: TextField(
          controller: _searchCtl,
          textAlignVertical: TextAlignVertical.center,     // keep text centered
          style: TextStyle(fontSize: fontSize),
          decoration: InputDecoration(
            hintText: 'Search…',
            isDense: true,                                  // removes extra vertical space
            filled: true,
            fillColor: const Color(0xFFF7F7F7),

            // tune icon box to fit shorter heights
            prefixIcon: const Icon(Icons.search),
            prefixIconConstraints: BoxConstraints(
              minWidth: height,                             // keeps icon box square-ish
              minHeight: height,
            ),

            // inner paddings (keep text vertically centered)
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14,
              // simple centering: let SizedBox(height) drive the height
              vertical: 0,
            ),

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(radius),
              borderSide: BorderSide.none,
            ),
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
          color: Colors.teal,
          icon: Icons.school,
          title: 'Faculty',
          open: _openFaculty,
          onToggle: () => setState(() => _openFaculty = !_openFaculty),
          child: _facultyContent(data),
        ),
        _roleCard(
          color: Colors.indigo,
          icon: Icons.groups,
          title: 'Clubs',
          open: _openClubs,
          onToggle: () => setState(() => _openClubs = !_openClubs),
          child: _clubsContent(data),
        ),
        _roleCard(
          color: Colors.brown,
          icon: Icons.badge,
          title: 'Others',
          open: _openOthers,
          onToggle: () => setState(() => _openOthers = !_openOthers),
          child: _othersContent(data),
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
          spacing: 8,
          runSpacing: 10,
          children: items
              .map((o) => _pill(o, _categorySel.contains(o.id), const Color.fromARGB(255, 64, 80, 107),
                  onTap: () => setState(() {
                        _categorySel.contains(o.id)
                            ? _categorySel.remove(o.id)
                            : _categorySel.add(o.id);
                      })))
              .toList(),
        ),
      ],
    );
  }

  /* ─────────── Role card ─────────── */
  Widget _roleCard({
    required Color color,
    required IconData icon,
    required String title,
    required bool open,
    required VoidCallback onToggle,
    required Widget child,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
              blurRadius: 12, color: Color(0x14000000), offset: Offset(0, 4))
        ],
        border: Border.all(color: const Color(0xFFEAEAEA)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withOpacity(.12),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(title,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700))),
                  Icon(open ? Icons.expand_less : Icons.expand_more,
                      color: Colors.black54),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 160),
            crossFadeState:
                open ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: child,
            ),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  // Faculty content: filter faculties by name OR by matching departments
  Widget _facultyContent(FilterData data) {
    // when not searching -> behave as usual
    if (_query.isEmpty) {
      final items = data.faculties;
      return Column(children: items.map((f) => _facultyBlock(data, f)).toList());
    }

    // when searching -> include faculty if:
    // - faculty name matches, OR
    // - any of its departments match
    final List<OptionItem> result = [];
    for (final f in data.faculties) {
      final List<OptionItem> depts = data.departmentsByFaculty[f.id] ?? const <OptionItem>[];
      final bool facMatch = _matches(f.label);
      final bool anyDeptMatch = depts.any((d) => _matches(d.label));
      if (facMatch || anyDeptMatch) {
        result.add(f);
      }
    }

    return Column(children: result.map((f) => _facultyBlock(data, f)).toList());
  }

// Build one Faculty block; auto-show dept while searching if there are matches.
Widget _facultyBlock(FilterData data, OptionItem faculty) {
  final fid = faculty.id;
  final selected = _facultySel.contains(fid);

  // all depts under this faculty
  final List<OptionItem> allDepts = data.departmentsByFaculty[fid] ?? const <OptionItem>[];
  final bool hasDepts = allDepts.isNotEmpty;

  // expanded state (user toggle)
  final bool openDept = _deptOpenByFaculty[fid] ?? false;

  // during search: check if any dept matches the query
  final bool anyDeptMatchWhenSearching =
      _query.isNotEmpty && allDepts.any((d) => _matches(d.label));

  // show dept area:
  // - if user expanded (openDept), OR
  // - if searching AND there is at least one matching dept
  final bool showDeptArea = hasDepts && (openDept || anyDeptMatchWhenSearching);

  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFF9FAFB),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFECECEC)),
    ),
    child: Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
          leading: Checkbox(
            value: selected,
            onChanged: (_) => setState(() {
              if (selected) {
                _facultySel.remove(fid);
                if (hasDepts) {
                  final allIds = allDepts.map((e) => e.id);
                  _deptSel.removeAll(allIds);
                }
              } else {
                _facultySel.add(fid);
                if (hasDepts) {
                  final allIds = allDepts.map((e) => e.id);
                  _deptSel.addAll(allIds);
                }
              }
            }),
            activeColor: Colors.teal,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          title: Text(
            faculty.label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: selected ? Colors.teal : Colors.black87,
            ),
          ),
          trailing: hasDepts
              ? IconButton(
                  icon: Icon(openDept ? Icons.expand_less : Icons.expand_more),
                  onPressed: () => setState(() => _deptOpenByFaculty[fid] = !openDept),
                )
              : const SizedBox.shrink(),
          // tap row toggles only selection (no auto expand)
          onTap: () => setState(() {
            if (selected) {
              _facultySel.remove(fid);
              if (hasDepts) {
                final allIds = allDepts.map((e) => e.id);
                _deptSel.removeAll(allIds);
              }
            } else {
              _facultySel.add(fid);
              if (hasDepts) {
                final allIds = allDepts.map((e) => e.id);
                _deptSel.addAll(allIds);
              }
            }
          }),
        ),

        if (showDeptArea) _deptList(data, fid),
      ],
    ),
  );
}

// Department list; filters by search query when typing.
Widget _deptList(FilterData data, String fid) {
  final allDepts = data.departmentsByFaculty[fid] ?? const <OptionItem>[];

  // filter depts by query (when searching)
  final List<OptionItem> depts = _query.isEmpty
      ? allDepts
      : allDepts.where((d) => _matches(d.label)).toList();

  // if faculty has no depts at all (safety)
  if (allDepts.isEmpty) {
    return const SizedBox.shrink();
  }

  // if searching but no matches
  if (_query.isNotEmpty && depts.isEmpty) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text('No departments match your search',
            style: TextStyle(color: Colors.black54)),
      ),
    );
  }

  // select-all reflects "all departments under this faculty" (not just filtered)
  final Set<String> allIds = allDepts.map((e) => e.id).toSet();
  final bool allSelected = allIds.isNotEmpty && allIds.every(_deptSel.contains);

  return Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Select all (hidden only if faculty truly has no depts)
        InkWell(
          onTap: () => setState(() {
            if (allSelected) {
              _deptSel.removeAll(allIds);
              _facultySel.remove(fid); // keep in sync
            } else {
              _deptSel.addAll(allIds);
              _facultySel.add(fid);    // keep in sync
            }
          }),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: allSelected ? Colors.teal.withOpacity(.8) : const Color(0xFFF0F0F0),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              allSelected ? 'Unselect all' : 'Select all',
              style: TextStyle(color: allSelected ? Colors.white : Colors.black87),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // show (filtered) department pills
        Wrap(
          spacing: 8, runSpacing: 10,
          children: depts.map((o) => _pill(
            o,
            _deptSel.contains(o.id),
            Colors.teal.shade700,
            onTap: () => setState(() {
              // toggle one dept
              if (_deptSel.contains(o.id)) {
                _deptSel.remove(o.id);
              } else {
                _deptSel.add(o.id);
              }

              // auto-sync faculty checkbox when all depts selected / not all
              final bool nowAllSelected =
                  allIds.isNotEmpty && allIds.every(_deptSel.contains);
              if (nowAllSelected) {
                _facultySel.add(fid);
              } else {
                _facultySel.remove(fid);
              }
            }),
          )).toList(),
        ),
      ],
    ),
  );
}


  /* ─────────── Clubs + Others ─────────── */
  Widget _clubsContent(FilterData data) {
    final items = _filtered(data.clubs);
    return Wrap(
      spacing: 8,
      runSpacing: 10,
      children: items
          .map((o) => _pill(o, _clubSel.contains(o.id), Colors.indigo,
              onTap: () => setState(() {
                    _clubSel.contains(o.id)
                        ? _clubSel.remove(o.id)
                        : _clubSel.add(o.id);
                  })))
          .toList(),
    );
  }

  Widget _othersContent(FilterData data) {
    final items = _filtered(data.roles);
    return Wrap(
      spacing: 8,
      runSpacing: 10,
      children: items
          .map((o) => _pill(o, _rolesSel.contains(o.id), Colors.brown,
              onTap: () => setState(() {
                    _rolesSel.contains(o.id)
                        ? _rolesSel.remove(o.id)
                        : _rolesSel.add(o.id);
                  })))
          .toList(),
    );
  }

  /* ─────────── Pill (chip) ─────────── */
  Widget _pill(OptionItem o, bool selected, Color color,
      {required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color : const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          o.label,
          style: TextStyle(
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : Colors.black87),
        ),
      ),
    );
  }

  // helper: case-insensitive contains
  bool _matches(String s) {
    if (_query.isEmpty) return true;
    return s.toLowerCase().contains(_query.toLowerCase());
  }

  /* ─────────── Helpers ─────────── */
  List<OptionItem> _filtered(List<OptionItem> xs) {
    if (_query.isEmpty) return xs;
    final q = _query.toLowerCase();
    return xs.where((e) => e.label.toLowerCase().contains(q)).toList();
  }

  /* ─────────── Bottom Buttons ─────────── */
  Widget _bottomButtons() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(() {
                _facultySel.clear();
                _clubSel.clear();
                _categorySel.clear();
                _deptSel.clear();
                _rolesSel.clear();
              }),
              style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.sage,              // text/icon color
              side: const BorderSide(color: AppColors.sage),// border color
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60)),
            ),
              child: const Text('Clear'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(
                  FilterSheetResult(
                    facultyIds: _facultySel,
                    clubIds: _clubSel,
                    categoryIds: _categorySel,
                    departmentIds: _deptSel,
                    rolesIds: _rolesSel,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.sage, // filled color
              foregroundColor: Colors.white,        // text/icon color
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(60)),
              elevation: 2, // slight lift
            ),
              child: const Text('Apply'),
            ),
          ),
        ],
      ),
    );
  }
}

/* ─────────── Mock data for demo ─────────── */
Future<FilterData> mockLoadFilters() async {
  await Future.delayed(const Duration(milliseconds: 250));
  final faculties = const [
    OptionItem('eng', 'Engineering'),
    OptionItem('sci', 'Science'),
    OptionItem('eco', 'Economics'),
    OptionItem('arch', 'Architecture'),
    OptionItem('bus', 'Business Administration'),
  ];
  final departments = <String, List<OptionItem>>{
    'eng': [
      OptionItem('eng.comp', 'Computer Engineering'),
      OptionItem('eng.elec', 'Electrical Engineering'),
      OptionItem('eng.civ', 'Civil Engineering'),
      OptionItem('eng.me', 'Mechanical Engineering'),
    ],
    'sci': [
      OptionItem('sci.math', 'Mathematics'),
      OptionItem('sci.phys', 'Physics'),
      OptionItem('sci.chem', 'Chemistry'),
    ],
  };
  final clubs = const [
    OptionItem('music', 'Music Club'),
    OptionItem('film', 'Film Club'),
    OptionItem('coding', 'Coding Club'),
    OptionItem('vol', 'Volunteer Club'),
    OptionItem('sport', 'Sports Club'),
  ];
  final categories = const [
    OptionItem('market', 'Marketplace'),
    OptionItem('study', 'Study / Tutoring'),
    OptionItem('event', 'Events'),
    OptionItem('life', 'Lifestyle'),
    OptionItem('job', 'Jobs / Internships'),
  ];
  final rolesOthers = const [
    OptionItem('student', 'Student'),
    OptionItem('teacher', 'Teacher'),
    OptionItem('staff', 'Staff'),
  ];

  return FilterData(
    faculties: faculties,
    clubs: clubs,
    categories: categories,
    roles: rolesOthers,
    departmentsByFaculty: departments,
  );
}