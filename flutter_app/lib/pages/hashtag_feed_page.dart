// lib/pages/hashtag_feed_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../components/header_section_explore.dart'; // AvatarButton / SettingsButton
import '../components/search_bar.dart';       // SearchBarField
import '../components/post_card.dart';        // PostCard ของคุณ
import '../models/post.dart' as models;

import '../components/filter_pill.dart';
import 'filter_sheet.dart';

class HashtagFeedPage extends StatefulWidget {
  final String hashtag;        // "#อยากลาออก" หรือ "อยากลาออก"
  final String? initialQuery;

  const HashtagFeedPage({
    super.key,
    required this.hashtag,
    this.initialQuery,
  });

  @override
  State<HashtagFeedPage> createState() => _HashtagFeedPageState();
}

class _HashtagFeedPageState extends State<HashtagFeedPage> {
  // ---- API base ----
  static const _defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://backend-xe4h.onrender.com',
  );
  late final _api = _HashtagApi(baseUrl: _defaultBaseUrl);

  // ---- State ----
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();

  bool _loading = true;
  bool _fetchingMore = false;
  String? _error;

  String get _tagNoHash =>
      widget.hashtag.startsWith('#') ? widget.hashtag.substring(1) : widget.hashtag;

  String? _nextCursor;
  List<HashtagPost> _items = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null) _searchCtrl.text = widget.initialQuery!;
    _searchCtrl.addListener(() => setState(() {})); // realtime filter
    _loadFirstPage();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ---- Data ----
  Future<void> _loadFirstPage() async {
    setState(() {
      _loading = true;
      _error = null;
      _items = [];
      _nextCursor = null;
    });
    try {
      final res = await _api.fetchHashtag(
        hashtag: _tagNoHash,
        limit: 20,
      );
      setState(() {
        _items = res.items;
        _nextCursor = res.nextCursor;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _fetchMore() async {
    if (_fetchingMore || _nextCursor == null) return;
    setState(() => _fetchingMore = true);
    try {
      final res = await _api.fetchHashtag(
        hashtag: _tagNoHash,
        cursor: _nextCursor,
        limit: 20,
      );
      setState(() {
        _items.addAll(res.items);
        _nextCursor = res.nextCursor;
        _fetchingMore = false;
      });
    } catch (_) {
      setState(() => _fetchingMore = false);
    }
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 320) {
      _fetchMore();
    }
  }

  void _toggleLike(HashtagPost p) {
    setState(() {
      final i = _items.indexWhere((x) => x.id == p.id);
      if (i == -1) return;
      final cur = _items[i];
      _items[i] = cur.copyWith(
        isLiked: !cur.isLiked,
        likeCount: cur.isLiked ? cur.likeCount - 1 : cur.likeCount + 1,
      );
    });
  }

  List<HashtagPost> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _items;
    return _items.where((e) {
      final t = (e.username + e.text).toLowerCase();
      return t.contains(q);
    }).toList();
  }

  // ---- UI ----
  @override
  Widget build(BuildContext context) {
    return Scaffold(
       appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
            child: Row(
              children: [
                // ← back
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),

                // Search
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: SearchBarField(
                      controller: _searchCtrl,
                      hintText: 'Search in #$_tagNoHash',
                      onSubmitted: (_) => setState(() {}),
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // ⬅️ Filter pill (แทน Cancel)
                FilterPill(
                  label: 'Filter',
                  leading: Icons.filter_list,
                  onTap: () async {
                    final res = await showModalBottomSheet<FilterSheetResult>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => FilterBottomSheet(
                        loadFilters: mockLoadFilters,   // TODO: เปลี่ยนเป็น API จริงได้
                      ),
                    );
                    if (res != null) {
                      // TODO: ใช้ res เพื่อเรียก API/ฟิลเตอร์โพสต์ตามเงื่อนไขที่เลือก
                      // ตัวอย่างชั่วคราว: แค่ snackBar โชว์ว่ามีการเลือก
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Applied filter: ${res.categoryIds.length} categories, '
                            '${res.facultyIds.length} faculties, ${res.departmentIds.length} depts, '
                            '${res.clubIds.length} clubs, ${res.rolesIds.length} roles')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),

      body: RefreshIndicator(
        onRefresh: _loadFirstPage,
        child: _buildBody(),
      ),
    );
  }

  // Header: "Trending ↑" (center) + ชื่อแฮชแท็ก
  Widget _trendingHeader() {
    final color = Theme.of(context).colorScheme.primary; // เปลี่ยนเป็น AppColors.deepGreen ได้
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Trending',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: color,
                    letterSpacing: .3,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.trending_up_rounded, size: 18, color: color),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Center(
            child: Text(
              '# $_tagNoHash',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: 12,
        itemBuilder: (_, __) => _skeletonTile(),
      );
    }

    if (_error != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          Icon(Icons.warning_amber_rounded,
              size: 48, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: 12),
          const Center(child: Text('โหลดโพสต์ไม่สำเร็จ')),
          const SizedBox(height: 8),
          Center(
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: FilledButton(
              onPressed: _loadFirstPage,
              child: const Text('ลองใหม่'),
            ),
          ),
        ],
      );
    }

    final list = _filtered;

    // +2 = 1 แถวหัวข้อ + 1 แถวท้าย (loading/จบรายการ)
    return ListView.separated(
      controller: _scrollCtrl,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: list.length + 2,
      separatorBuilder: (_, index) =>
          index == 0 ? const SizedBox.shrink() : const SizedBox(height: 6), // ไม่มีเส้นคั่น
      itemBuilder: (context, index) {
        if (index == 0) return _trendingHeader();

        // แถวท้าย
        if (index == list.length + 1) {
          if (_nextCursor != null || _fetchingMore) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return const SizedBox(height: 24);
        }

        final p = list[index - 1];

        // map -> models.Post เพื่อใช้กับ PostCard ของคุณ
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
          onToggleLike: () => _toggleLike(p),
          onCommentTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('คอมเมนต์ของโพสต์ ${p.id}')),
            );
          },
          onCardTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('เปิดโพสต์ของ @${p.username}')),
            );
          },
          onAvatarTap: () {},
        );
      },
    );
  }

  Widget _skeletonTile() {
    return ListTile(
      leading: const CircleAvatar(backgroundColor: Colors.black12),
      title: Container(
        height: 14,
        margin: const EdgeInsets.only(right: 80),
        decoration: BoxDecoration(
          color: Colors.black12, borderRadius: BorderRadius.circular(6),
        ),
      ),
      subtitle: Container(
        height: 12,
        margin: const EdgeInsets.only(top: 8, right: 140),
        decoration: BoxDecoration(
          color: Colors.black12, borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}

// ===== Model & API (เฉพาะหน้าแฮชแท็ก) =====

class HashtagPost {
  final String id;
  final String username;
  final String avatarUrl;
  final String text;
  final int likeCount;
  final int commentCount;
  final DateTime createdAt;

  // ✅ เพิ่มเติมเพื่อ map ไปยัง models.Post / UI
  final String? userId;
  final String? category;
  final List<String>? roles;
  final String? picture;
  final String? video;
  final bool isLiked;

  HashtagPost({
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

  HashtagPost copyWith({
    int? likeCount,
    bool? isLiked,
  }) {
    return HashtagPost(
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
  }

  factory HashtagPost.fromJson(Map<String, dynamic> j) => HashtagPost(
        id: j['id']?.toString() ?? '',
        username: (j['username'] ?? '').toString(),
        avatarUrl: (j['avatarUrl'] as String?) ?? 'https://i.pravatar.cc/150?img=3',
        text: (j['text'] ?? '').toString(),
        likeCount: (j['likeCount'] ?? 0) as int,
        commentCount: (j['commentCount'] ?? 0) as int,
        createdAt: DateTime.tryParse(j['createdAt'] ?? '') ?? DateTime.now(),
        userId: j['userId'] as String?,
        category: j['category'] as String?,
        roles: (j['roles'] as List?)?.map((e) => e.toString()).toList(),
        picture: j['picture'] as String?,
        video: j['video'] as String?,
        isLiked: (j['isLiked'] ?? false) as bool,
      );
}

class HashtagResponse {
  final List<HashtagPost> items;
  final String? nextCursor;
  HashtagResponse({required this.items, this.nextCursor});
}

class _HashtagApi {
  final String baseUrl;
  _HashtagApi({required this.baseUrl});

  Future<HashtagResponse> fetchHashtag({
    required String hashtag,
    String? cursor,
    int limit = 20,
  }) async {
    // แนะนำ backend: GET /posts?hashtag=<tag>&limit=20&cursor=...
    final uri = Uri.parse('$baseUrl/posts').replace(queryParameters: {
      'hashtag': hashtag, // ส่งแบบไม่ใส่ # เช่น "อยากลาออก"
      'limit': '$limit',
      if (cursor != null) 'cursor': cursor,
    });

    try {
      final resp = await http.get(uri, headers: {'Accept': 'application/json'});
      if (resp.statusCode == 200) {
        final data = json.decode(resp.body) as Map<String, dynamic>;
        final items = (data['items'] as List)
            .map((e) => HashtagPost.fromJson(e as Map<String, dynamic>))
            .toList();
        final next = data['nextCursor'] as String?;
        return HashtagResponse(items: items, nextCursor: next);
      }
      return _mock(hashtag: hashtag, cursor: cursor, limit: limit);
    } catch (_) {
      return _mock(hashtag: hashtag, cursor: cursor, limit: limit);
    }
  }

  // ---- Mock + pagination ----
  HashtagResponse _mock({
    required String hashtag,
    String? cursor,
    int limit = 20,
  }) {
    final tag = hashtag.startsWith('#') ? hashtag.substring(1) : hashtag;

    // seed โพสต์ 30 รายการ (ให้มีรูป/บทบาท/like เริ่มต้น)
    final seeds = List<HashtagPost>.generate(30, (i) {
      final users = ['โนบิตะดังชิสุกะ', 'sunachacha', 'punpunheaw', 'coderkid', 'mango_milk', 'thx_jane'];
      final roles = [
        ['KUBS', 'Freshman'],
        ['ECON', 'Freshman'],
        ['ECON', 'MC'],
        ['ENG', 'Junior'],
        ['SCI', 'Senior'],
        ['ARTS', 'Sophomore'],
      ];
      final u = users[i % users.length];
      final rr = roles[i % roles.length];
      final like = 11000 + (i * 321) % 8000;
      final cmt = 200 + (i * 17) % 400;

      return HashtagPost(
        id: 'mock-$i',
        username: u,
        avatarUrl: 'https://i.pravatar.cc/150?img=${(i % 70) + 1}',
        text: 'โพสต์ที่ ${i + 1}: พูดคุยเกี่ยวกับ #$tag | ${rr[0]} · ${rr[1]} — วันนี้รู้สึกว่าเรียนหนักมาก แต่จะสู้ต่อ! #$tag',
        likeCount: like,
        commentCount: cmt,
        createdAt: DateTime.now().subtract(Duration(minutes: i * 7)),
        picture: i % 3 == 0 ? 'https://picsum.photos/seed/$tag$i/800/450' : null,
        video: null,
        userId: 'u_$i',
        category: 'announcement',
        roles: rr.map((e) => e.toString()).toList(),
        isLiked: i % 5 == 0,
      );
    });

    // pagination แบบง่าย: cursor = start index
    final start = int.tryParse(cursor ?? '0') ?? 0;
    final end = (start + limit).clamp(0, seeds.length).toInt();
    final pageItems = seeds.sublist(start, end);
    final next = end < seeds.length ? '$end' : null;

    return HashtagResponse(items: pageItems, nextCursor: next);
  }
}
