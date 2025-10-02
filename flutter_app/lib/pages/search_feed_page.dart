// lib/pages/search_feed_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../components/search_bar.dart';
import '../components/post_card.dart';
import '../models/post.dart' as models;

import '../components/filter_pill.dart';
import '../components/filter_sheet.dart';

class SearchFeedPage extends StatefulWidget {
  final String? initialQuery; // รับคำจาก SearchingPage

  const SearchFeedPage({super.key, this.initialQuery});

  @override
  State<SearchFeedPage> createState() => _SearchFeedPageState();
}

class _SearchFeedPageState extends State<SearchFeedPage> {
  // ---- API base ----
  static const _defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://backend-xe4h.onrender.com',
  );
  late final _api = _SearchApi(baseUrl: _defaultBaseUrl);

  // ---- UI/State ----
  final _ctrl = TextEditingController();
  bool _loading = false;
  String? _error;
  List<SearchPost> _items = [];

  // ✅ เก็บตัวกรองที่เลือกไว้
  FilterSheetResult _filters = const FilterSheetResult();

  int get _activeFilterCount =>
      _filters.facultyIds.length +
      _filters.departmentIds.length +
      _filters.clubIds.length +
      _filters.categoryIds.length +
      _filters.rolesIds.length;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _ctrl.text = widget.initialQuery!;
      _runSearch(widget.initialQuery!);
    }
  }

  // เปิดฟิลเตอร์ชีต
  Future<void> _openFilterSheet() async {
    final res = await showModalBottomSheet<FilterSheetResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FilterBottomSheet(
        loadFilters: mockLoadFilters, // <-- ฟังก์ชันโหลดตัวเลือก (mock)
        initial: _filters,            // เริ่มด้วยค่าที่เลือกไว้เดิม
      ),
    );
    if (res != null) {
      setState(() => _filters = res);
      // คุณอาจเรียกค้นหาใหม่โดยส่งตัวกรองไปแบ็กเอนด์ที่นี่
      if (_ctrl.text.trim().isNotEmpty) {
        _runSearch(_ctrl.text.trim());
      }
    }
  }

  Future<void> _runSearch(String q) async {
    final query = q.trim();
    if (query.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
      _items = [];
    });

    try {
      await _api.sendQuery(query);

      // 👉 ตัวอย่างการ “ส่งฟิลเตอร์” ไปกับคำค้น (แล้วแต่ API จริงของคุณ)
      final res = await _api.searchPosts(
        query: query,
        limit: 20,
        // ตัวอย่าง pack filters ใส่เป็น JSON string ในพารามิเตอร์ (ปรับตามแบ็กเอนด์จริง)
        filters: {
          'faculties': _filters.facultyIds.toList(),
          'departments': _filters.departmentIds.toList(),
          'clubs': _filters.clubIds.toList(),
          'categories': _filters.categoryIds.toList(),
          'roles': _filters.rolesIds.toList(),
        },
      );

      setState(() {
        _items = res.items;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

 //------------------------UI--------------------------//
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Header: ← Back | [ Search ] | FilterPill
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: SearchBarField(
                        controller: _ctrl,
                        hintText: 'Search',
                        onSubmitted: _runSearch,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // FilterPill
                  FilterPill(
                    label: _activeFilterCount > 0
                        ? 'filter (${_activeFilterCount})'
                        : 'filter',
                    selected: _activeFilterCount > 0,
                    leading: Icons.filter_list,
                    onTap: _openFilterSheet,
                  ),
                ],
              ),
            ),
          ),

          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView.builder(
        itemCount: 12,
        itemBuilder: (_, __) => _skeletonTile(),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber_rounded, size: 48),
              const SizedBox(height: 12),
              Text(
                'Search failed\n$_error',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Try searching for people, topics, or keywords'),
        ),
      );
    }

    return ListView.separated(
      itemCount: _items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, i) {
        final p = _items[i];
        final mpost = models.Post(
          id: p.id,
          userId: p.userId ?? 'u_${p.username}',
          profilePic: p.avatarUrl,
          username: p.username,
          category: p.category ?? '',
          message: p.text,
          likeCount: p.likeCount,
          comment: p.commentCount,
          authorRoles: p.roles ?? const <String>[],
          visibilityRoles: const <String>[],
          timeStamp: p.createdAt,
          picture: p.picture,
          video: p.video,
        );

        return PostCard(
          post: mpost,
          isLiked: p.isLiked,
          likeCount: p.likeCount,
          commentCount: p.commentCount,
          onToggleLike: () {
            setState(() {
              _items[i] = p.copyWith(
                isLiked: !p.isLiked,
                likeCount: p.isLiked ? p.likeCount - 1 : p.likeCount + 1,
              );
            });
          },
          onCommentTap: () {},
          onCardTap: () {},
          onAvatarTap: () {},
        );
      },
    );
  }

  Widget _skeletonTile() => ListTile(
        leading: const CircleAvatar(backgroundColor: Colors.black12),
        title: Container(
          height: 14,
          margin: const EdgeInsets.only(right: 80),
          decoration: BoxDecoration(
            color: Colors.black12,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        subtitle: Container(
          height: 12,
          margin: const EdgeInsets.only(top: 8, right: 140),
          decoration: BoxDecoration(
            color: Colors.black12,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      );
}

/// ===== Mock Model & API =====

class SearchPost {
  final String id;
  final String username;
  final String avatarUrl;
  final String text;
  final int likeCount;
  final int commentCount;
  final DateTime createdAt;

  final String? userId;
  final String? category;
  final List<String>? roles;
  final String? picture;
  final String? video;
  final bool isLiked;

  SearchPost({
    required this.id,
    required this.username,
    required this.avatarUrl,
    required this.text,
    required this.likeCount,
    required this.commentCount,
    required this.createdAt,
    this.userId,
    this.category,
    this.roles,
    this.picture,
    this.video,
    this.isLiked = false,
  });

  SearchPost copyWith({int? likeCount, bool? isLiked}) => SearchPost(
        id: id,
        username: username,
        avatarUrl: avatarUrl,
        text: text,
        likeCount: likeCount ?? this.likeCount,
        commentCount: commentCount,
        createdAt: createdAt,
        userId: userId,
        category: category,
        roles: roles,
        picture: picture,
        video: video,
        isLiked: isLiked ?? this.isLiked,
      );

  factory SearchPost.fromJson(Map<String, dynamic> j) => SearchPost(
        id: (j['id'] ?? '').toString(),
        username: (j['username'] ?? '').toString(),
        avatarUrl:
            (j['avatarUrl'] as String?) ?? 'https://i.pravatar.cc/150?img=5',
        text: (j['text'] ?? '').toString(),
        likeCount: (j['likeCount'] ?? 0) as int,
        commentCount: (j['commentCount'] ?? 0) as int,
        createdAt: DateTime.tryParse(j['createdAt']?.toString() ?? '') ??
            DateTime.now(),
        userId: j['userId'] as String?,
        category: j['category'] as String?,
        roles: (j['roles'] as List?)?.map((e) => e.toString()).toList(),
        picture: j['picture'] as String?,
        video: j['video'] as String?,
        isLiked: (j['isLiked'] ?? false) as bool,
      );
}

class SearchResponse {
  final List<SearchPost> items;
  final String? nextCursor;
  SearchResponse({required this.items, this.nextCursor});
}

class _SearchApi {
  final String baseUrl;
  _SearchApi({required this.baseUrl});

  Future<void> sendQuery(String query) async {
    try {
      final uri = Uri.parse('$baseUrl/search/log');
      await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'q': query, 'ts': DateTime.now().toIso8601String()}),
      );
    } catch (_) {
      await Future.delayed(const Duration(milliseconds: 120));
    }
  }

  Future<SearchResponse> searchPosts({
    required String query,
    int limit = 20,
    Map<String, dynamic>? filters, // ✅ รับตัวกรอง (จะส่งต่อเป็น queryParams)
  }) async {
    final qp = <String, String>{
      'q': query,
      'limit': '$limit',
      if (filters != null) 'filters': jsonEncode(filters), // ตัวอย่างการแนบ filters
    };

    final uri =
        Uri.parse('$baseUrl/search/posts').replace(queryParameters: qp);

    try {
      final resp = await http.get(uri, headers: {'Accept': 'application/json'});
      if (resp.statusCode == 200) {
        final data = json.decode(resp.body) as Map<String, dynamic>;
        final items = (data['items'] as List)
            .map((e) => SearchPost.fromJson(e as Map<String, dynamic>))
            .toList();
        return SearchResponse(
            items: items, nextCursor: data['nextCursor'] as String?);
      }
      return _mock(query: query, limit: limit);
    } catch (_) {
      return _mock(query: query, limit: limit);
    }
  }

  // Mock ใช้ข้อความที่พิมพ์เป็น seed (ไม่สนใจ filters)
  SearchResponse _mock({required String query, int limit = 20}) {
    final seeds = List<SearchPost>.generate(limit, (i) {
      final like = 1200 + (i * 57) % 900;
      final cmt = 30 + (i * 3) % 80;
      return SearchPost(
        id: 's_${query}_$i',
        username: ['fernfern05', 'sunny_dev', 'ku_event', 'coding_club'][i % 4],
        avatarUrl: 'https://i.pravatar.cc/150?img=${(i % 60) + 1}',
        text: 'ผลการค้นหา "$query" — โพสต์ที่ ${i + 1}',
        likeCount: like,
        commentCount: cmt,
        createdAt: DateTime.now().subtract(Duration(minutes: i * 5)),
        picture:
            i % 3 == 0 ? 'https://picsum.photos/seed/$query$i/800/450' : null,
        video: null,
        userId: 'u_$i',
        category: 'search',
        roles: const ['student'],
        isLiked: i % 5 == 0,
      );
    });
    return SearchResponse(items: seeds, nextCursor: null);
  }
}
