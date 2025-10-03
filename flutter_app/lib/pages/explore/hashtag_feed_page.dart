// lib/pages/hashtag_feed_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../components/post_card.dart';        // ใช้การ์ดโพสต์ของโปรเจกต์
import '../../models/post.dart' as models;
import '../post_page.dart';

class HashtagFeedPage extends StatefulWidget {
  static const routeName = '/hashtag';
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
      body: RefreshIndicator(
        onRefresh: _loadFirstPage,
        child: _buildBody(),
      ),
    );
  }

  // ===== Header ภายในลิสต์ (แถวแรก) =====
  Widget _trendingHeader() {
    const trendingColor = Color(0xFF7C8F6A); // เขียวหม่นในภาพ
    return Container(
      color: const Color(0xFFF2F4EF),         // พื้นหลังอ่อนคล้ายภาพ
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- แถวบน: avatar | Trending | KU logo ---
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                InkWell(
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('เปิดโปรไฟล์')),
                    );
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: const CircleAvatar(
                    radius: 20,
                    backgroundImage:
                        NetworkImage('https://i.pravatar.cc/150?img=3'),
                  ),
                ),

                const Spacer(),

                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text(
                      'Trending',
                      style: TextStyle(
                        color: trendingColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 24,
                        letterSpacing: .2,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.trending_up_rounded,
                        size: 18, color: trendingColor),
                  ],
                ),

                const Spacer(),

                Image.asset(
                  'assets/images/KU.png',
                  height: 45,
                  fit: BoxFit.contain,
                ),
              ],
            ),

            const SizedBox(height: 10),

            // --- แถวเสิร์ช + ปุ่มฟิลเตอร์ (สไตล์ในรูป) ---
            Row(
              children: [
                // กล่องเสิร์ช
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 2,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    height: 44,
                    alignment: Alignment.center,
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: 'Search events', // ตามภาพ
                        prefixIcon: Icon(Icons.search, size: 20),
                        prefixIconConstraints: BoxConstraints(minWidth: 32),
                      ),
                      textInputAction: TextInputAction.search,
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                // ปุ่ม filter แบบ pill
                InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () {
                    // เชื่อม FilterSheet จริงภายหลังได้
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('เปิดฟิลเตอร์')),
                    );
                  },
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDEDED),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.tune_rounded,
                            size: 18, color: Colors.black54),
                        SizedBox(width: 6),
                        Text('filter',
                            style: TextStyle(color: Colors.black54)),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // --- บรรทัดชื่อแท็ก (อยู่ใต้เสิร์ช) ---
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: Center(
                child: Text(
                  '# $_tagNoHash',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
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
          index == 0 ? const SizedBox.shrink() : const SizedBox(height: 6),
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

        // map -> models.Post เพื่อใช้กับ PostCard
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
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PostPage(post: mpost),
              ),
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

  // สำหรับ map ไปยัง models.Post / UI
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
        avatarUrl:
            (j['avatarUrl'] as String?) ?? 'https://i.pravatar.cc/150?img=3',
        text: (j['text'] ?? '').toString(),
        likeCount: (j['likeCount'] ?? 0) as int,
        commentCount: (j['commentCount'] ?? 0) as int,
        createdAt:
            DateTime.tryParse(j['createdAt'] ?? '') ?? DateTime.now(),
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
      'hashtag': hashtag, // ส่งไม่ใส่ # เช่น "อยากลาออก"
      'limit': '$limit',
      if (cursor != null) 'cursor': cursor,
    });

    try {
      final resp =
          await http.get(uri, headers: {'Accept': 'application/json'});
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

    // seed โพสต์ 30 รายการ (เดโม่)
    final seeds = List<HashtagPost>.generate(30, (i) {
      final users = [
        'โนบิตะดังชิสุกะ',
        'sunachacha',
        'punpunheaw',
        'coderkid',
        'mango_milk',
        'thx_jane'
      ];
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
        text:
            'โพสต์ที่ ${i + 1}: พูดคุยเกี่ยวกับ #$tag | ${rr[0]} · ${rr[1]} — วันนี้รู้สึกว่าเรียนหนักมาก แต่จะสู้ต่อ! #$tag',
        likeCount: like,
        commentCount: cmt,
        createdAt: DateTime.now().subtract(Duration(minutes: i * 7)),
        picture:
            i % 3 == 0 ? 'https://picsum.photos/seed/$tag$i/800/450' : null,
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
