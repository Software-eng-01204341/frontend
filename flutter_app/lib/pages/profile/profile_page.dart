/// lib/pages/profile_page.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../../components/bottom_nav.dart';
import '../app_shell.dart';
import '../login/auth_gate.dart';

import '../../services/auth_service.dart';
import '../../services/database_service.dart';

import '../../models/user.dart';
import '../../models/post.dart' as models;
import '../../components/post_card.dart';

import 'package:flutter_app/pages/profile/allergies.dart';
import 'package:flutter_app/pages/profile/role_page.dart';
import 'package:flutter_app/pages/post_detail.dart';

class ProfilePage extends StatefulWidget {
  final String? userId;
  final String? initialUsername;
  final String? initialName;
  final String? initialAvatarUrl;
  final String? initialBio;

  const ProfilePage({
    super.key,
    this.userId,
    this.initialUsername,
    this.initialName,
    this.initialAvatarUrl,
    this.initialBio,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // theme
  static const _green900 = Color(0xFF6F8C5D);
  static const _green700 = Color(0xFF7FA06B);
  static const _green400 = Color(0xFFAEC9A0);
  static const _green100 = Color(0xFFE8F0E4);
  static const _green050 = Color(0xFFF3F7F0);

  final _db = DatabaseService();

  bool _loading = true;
  String? _error;

  UserProfile? _user;

  bool _loadingPosts = true;
  String? _postsError;
  final List<models.Post> _posts = [];

  String? _usernameAlias;
  String? _phoneNumber;
  String? _avatarUrl;

  static const _kAliasKey = 'profile_username_alias';
  static const _kPhoneKey = 'profile_phone_number';
  static const _kAvatarUrlKey = 'profile_avatar_url';

  static const List<String> _sampleAvatars = [
    'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1547425260-76bcadfb4f2c?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1502685104226-ee32379fefbe?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1545996124-0501ebae84d5?q=80&w=800&auto=format&fit=crop',
    'https://images.unsplash.com/photo-1541534401786-2077eed87a74?q=80&w=800&auto=format&fit=crop',
  ];

  final Set<String> _liked = {};
  final Map<String, int> _likeCounts = {};
  final Map<String, int> _commentCounts = {};

  // ---------- helpers ----------
  void safeSetState(VoidCallback fn) {
    if (!mounted) return;
    setState(fn);
  }

  String _pid(models.Post p) {
    try { final v = (p as dynamic).id; if (v != null) return '$v'; } catch (_) {}
    try { final v = (p as dynamic).oid; if (v != null) return '$v'; } catch (_) {}
    try { final v = (p as dynamic).postId; if (v != null) return '$v'; } catch (_) {}
    try {
      final v = (p as dynamic)._id;
      if (v is Map && v[r'$oid'] != null) return v[r'$oid'].toString();
    } catch (_) {}
    return '';
  }

  int _initialLikeCount(models.Post p) {
    try { final v = (p as dynamic).likeCount; if (v is int) return v; } catch (_) {}
    try { final v = (p as dynamic).likes; if (v is int) return v; } catch (_) {}
    try { final v = (p as dynamic).like_count; if (v is int) return v; } catch (_) {}
    return 0;
  }

  int _initialCommentCount(models.Post p) {
    try { final v = (p as dynamic).commentCount; if (v is int) return v; } catch (_) {}
    try { final v = (p as dynamic).comments; if (v is int) return v; } catch (_) {}
    try { final v = (p as dynamic).comment_count; if (v is int) return v; } catch (_) {}
    return 0;
  }

  bool _initialLikedFlag(models.Post p) {
    try { final v = (p as dynamic).liked; if (v is bool) return v; } catch (_) {}
    try { final v = (p as dynamic).isLiked; if (v is bool) return v; } catch (_) {}
    try { final v = (p as dynamic).likedByMe; if (v is bool) return v; } catch (_) {}
    try { final v = (p as dynamic).hasLiked; if (v is bool) return v; } catch (_) {}
    return false;
  }

  void _primeCountsFromPosts(List<models.Post> list) {
    for (final p in list) {
      final id = _pid(p);
      if (id.isEmpty) continue;
      _likeCounts[id] ??= _initialLikeCount(p);
      _commentCounts[id] ??= _initialCommentCount(p);
      if (_initialLikedFlag(p)) _liked.add(id);
    }
  }

  Future<void> _toggleLikePost(String postId) async {
    if (postId.isEmpty) return;
    final wasLiked = _liked.contains(postId);

    safeSetState(() {
      if (wasLiked) {
        _liked.remove(postId);
        _likeCounts[postId] = (_likeCounts[postId] ?? 0) - 1;
        if ((_likeCounts[postId] ?? 0) < 0) _likeCounts[postId] = 0;
      } else {
        _liked.add(postId);
        _likeCounts[postId] = (_likeCounts[postId] ?? 0) + 1;
      }
    });

    try {
      final res = await _db.toggleLike(targetId: postId, targetType: 'post');
      safeSetState(() {
        if (res.liked) {
          _liked.add(postId);
        } else {
          _liked.remove(postId);
        }
        _likeCounts[postId] = res.likeCount;
      });
    } catch (e) {
      safeSetState(() {
        if (wasLiked) {
          _liked.add(postId);
          _likeCounts[postId] = (_likeCounts[postId] ?? 0) + 1;
        } else {
          _liked.remove(postId);
          _likeCounts[postId] = (_likeCounts[postId] ?? 1) - 1;
          if ((_likeCounts[postId] ?? 0) < 0) _likeCounts[postId] = 0;
        }
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Like failed: $e')),
      );
    }
  }

  Future<void> _openPostDetail(models.Post p) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PostPage(post: p)),
    );
  }

  Future<void> _openAllergies() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AllergiesPage()),
    );
  }

  Future<void> _openRoles() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const RolePage()),
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    safeSetState(() { _loading = true; _error = null; });

    try {
      if (_isMine) {
        final sp = await SharedPreferences.getInstance();
        _usernameAlias = sp.getString(_kAliasKey) ?? widget.initialUsername;
        _phoneNumber   = sp.getString(_kPhoneKey);
        _avatarUrl     = sp.getString(_kAvatarUrlKey) ?? widget.initialAvatarUrl;
      } else {
        _usernameAlias = widget.initialUsername;
        _avatarUrl     = widget.initialAvatarUrl;
      }

      UserProfile u;
      if (widget.userId != null && widget.userId!.trim().isNotEmpty) {
        final map = await _db.getUserByObjectIdFiber(widget.userId!.trim());
        u = UserProfile.fromJson(map);
      } else {
        final map = await _db.getMeFiber();
        u = UserProfile.fromJson(map);
      }

      safeSetState(() {
        _user = u;
        _loading = false;
      });

      await _loadPostsFor(u);
    } catch (e) {
      safeSetState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadPostsFor(UserProfile u) async {
    safeSetState(() { _loadingPosts = true; _postsError = null; _posts.clear(); });

    try {
      List<models.Post> list;
      if (_isMine) {
        list = await _fetchMyPostsDirect();
      } else {
        final uid = (u.oid ?? u.id?.toString() ?? '').trim();
        list = await _fetchPostsByUserIdDirect(uid);
      }

      if (!mounted) return;
      safeSetState(() {
        _posts.addAll(list);
        _loadingPosts = false;
      });

      _primeCountsFromPosts(list);
      safeSetState(() {});
    } catch (e) {
      safeSetState(() {
        _postsError = e.toString();
        _loadingPosts = false;
      });
    }
  }

  Future<List<models.Post>> _fetchMyPostsDirect() async {
    final base = AuthService.I.apiBase.endsWith('/')
        ? AuthService.I.apiBase.substring(0, AuthService.I.apiBase.length - 1)
        : AuthService.I.apiBase;

    final headers = AuthService.I.headers(extra: const {'Accept': 'application/json'});

    final me = await _db.getMeFiber();
    final myId = (me['_id'] ?? me['id'] ?? me['oid'])?.toString();
    final myEmail = (me['email'] ?? me['Email'])?.toString();

    final candidates = <Uri>[
      Uri.parse('$base/posts/mine'),
      Uri.parse('$base/posts/me'),
      Uri.parse('$base/my/posts'),
      Uri.parse('$base/users/me/posts'),
      Uri.parse('$base/users/my/posts'),
      Uri.parse('$base/posts?mine=true'),
      Uri.parse('$base/posts?who=me'),
    ];

    for (final uri in candidates) {
      try {
        final r = await http.get(uri, headers: headers).timeout(const Duration(seconds: 12));
        if (r.statusCode != 200) continue;

        final raw = _extractRawList(r.body);
        if (raw.isEmpty) continue;

        final onlyMine = _filterToMineRaw(raw, myId: myId, myEmail: myEmail);
        if (onlyMine.isNotEmpty) {
          return onlyMine.map((e) => models.Post.fromJson(e)).toList();
        }
      } catch (_) {}
    }

    try {
      final uri = Uri.parse('$base/posts?limit=100');
      final r = await http.get(uri, headers: headers).timeout(const Duration(seconds: 12));
      if (r.statusCode == 200) {
        final raw = _extractRawList(r.body);
        final mineRaw = _filterToMineRaw(raw, myId: myId, myEmail: myEmail);
        return mineRaw.map((e) => models.Post.fromJson(e)).toList();
      }
    } catch (_) {}

    return const <models.Post>[];
  }

  Future<List<models.Post>> _fetchPostsByUserIdDirect(String userId) async {
    final uid = userId.trim();
    if (uid.isEmpty) return const <models.Post>[];

    final base = AuthService.I.apiBase.endsWith('/')
        ? AuthService.I.apiBase.substring(0, AuthService.I.apiBase.length - 1)
        : AuthService.I.apiBase;

    final headers = AuthService.I.headers(extra: const {'Accept': 'application/json'});

    final candidates = <Uri>[
      Uri.parse('$base/users/profile/${Uri.encodeComponent(uid)}/posts'),
      Uri.parse('$base/users/${Uri.encodeComponent(uid)}/posts'),
      Uri.parse('$base/posts/user/${Uri.encodeComponent(uid)}'),
      Uri.parse('$base/posts?user=$uid'),
      Uri.parse('$base/posts?user_id=$uid'),
      Uri.parse('$base/posts?authorId=$uid'),
      Uri.parse('$base/posts?author_id=$uid'),
      Uri.parse('$base/posts?who=$uid'),
    ];

    for (final uri in candidates) {
      try {
        final r = await http.get(uri, headers: headers).timeout(const Duration(seconds: 12));
        if (r.statusCode != 200) continue;
        final parsed = _parsePostsAny(r.body);
        if (parsed != null) return parsed;
      } catch (_) {}
    }
    return const <models.Post>[];
  }

  List<Map<String, dynamic>> _filterToMineRaw(
    List<Map<String, dynamic>> raw, {
    required String? myId,
    required String? myEmail,
  }) {
    if ((myId == null || myId.isEmpty) && (myEmail == null || myEmail.isEmpty)) {
      return const <Map<String, dynamic>>[];
    }

    return raw.where((m) {
      final author = (m['author'] ?? m['user'] ?? m['owner']) as Map<String, dynamic>?;
      final authorIdFlat =
          (m['authorId'] ?? m['author_id'] ?? m['userId'] ?? m['user_id'] ?? m['uid'])?.toString();
      final authorIdNest = (author?['_id'] ?? author?['id'] ?? author?['oid'])?.toString();

      final emailFlat = (m['authorEmail'] ?? m['email'] ?? m['user_email'])?.toString();
      final emailNest = (author?['email'])?.toString();

      final idMatch = myId != null && (authorIdFlat == myId || authorIdNest == myId);
      final mailMatch = myEmail != null && (emailFlat == myEmail || emailNest == myEmail);

      return idMatch || mailMatch;
    }).toList();
  }

  List<Map<String, dynamic>> _extractRawList(String body) {
    final txt = body.trim();
    if (txt.isEmpty) return const <Map<String, dynamic>>[];
    dynamic v;
    try {
      v = jsonDecode(txt);
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }

    if (v is List) {
      return v.whereType<Map<String, dynamic>>().toList();
    }
    if (v is Map<String, dynamic>) {
      final keys = ['items', 'Items', 'data', 'posts', 'list', 'result', 'results'];
      for (final k in keys) {
        final arr = v[k];
        if (arr is List) return arr.whereType<Map<String, dynamic>>().toList();
        if (arr is Map<String, dynamic>) {
          for (final kk in keys) {
            final arr2 = arr[kk];
            if (arr2 is List) return arr2.whereType<Map<String, dynamic>>().toList();
          }
        }
      }
    }
    return const <Map<String, dynamic>>[];
  }

  List<models.Post>? _parsePostsAny(String body) {
    final txt = body.trim();
    if (txt.isEmpty) return const <models.Post>[];
    dynamic parsed;
    try { parsed = jsonDecode(txt); } catch (_) { return const <models.Post>[]; }

    List<dynamic> arr;
    if (parsed is List) {
      arr = parsed;
    } else if (parsed is Map<String, dynamic>) {
      arr = (parsed['items'] ??
              parsed['Items'] ??
              parsed['data'] ??
              parsed['posts'] ??
              parsed['list'] ??
              parsed['result'] ??
              parsed['results']) as List<dynamic>? ??
          const [];
      if (arr.isEmpty) {
        final data = parsed['data'];
        if (data is Map<String, dynamic>) {
          arr = (data['items'] ?? data['posts'] ?? data['list'] ?? data['results']) as List<dynamic>? ?? const [];
        }
      }
    } else {
      arr = const [];
    }

    return arr.whereType<Map<String, dynamic>>().map((j) => models.Post.fromJson(j)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _green050,
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: _green700,
        surfaceTintColor: _green700,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _goBackToPrevious,
        ),
        actions: [
          if (_isMine)
            IconButton(
              tooltip: 'Logout',
              icon: const Icon(Icons.logout),
              onPressed: _logout,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError(_error!, onRetry: _load)
              : _buildScrollContent(context),
    );
  }

  Widget _buildScrollContent(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildProfileHeaderCard(context)),
        const SliverToBoxAdapter(child: SizedBox(height: 12)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6),
            child: Row(
              children: const [
                Icon(Icons.article_outlined, size: 18, color: Colors.black87),
                SizedBox(width: 6),
                Text('Your posts', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
        if (_loadingPosts)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (_postsError != null)
          SliverToBoxAdapter(child: _buildError(_postsError!, onRetry: () => _loadPostsFor(_user!)))
        else if (_posts.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('No posts yet', style: TextStyle(color: Colors.grey))),
            ),
          )
        else
          SliverList.builder(
            itemCount: _posts.length,
            itemBuilder: (context, i) {
              final p = _posts[i];
              final pid = _pid(p);
              return Padding(
                padding: EdgeInsets.fromLTRB(8, i == 0 ? 4 : 0, 8, 8),
                child: PostCard(
                  post: p,
                  isLiked: _liked.contains(pid),
                  likeCount: _likeCounts[pid] ?? 0,
                  commentCount: _commentCounts[pid] ?? 0,
                  onToggleLike: pid.isEmpty ? null : () => _toggleLikePost(pid),
                  onCommentTap: () => _openPostDetail(p),
                  onCardTap: () => _openPostDetail(p),
                  onAvatarTap: null,
                  onHashtagTap: (tag) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Hashtag: #$tag')),
                    );
                  },
                ),
              );
            },
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  Widget _buildProfileHeaderCard(BuildContext context) {
    final profileId = _user?.oid ?? _user?.id?.toString() ?? '—';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _green100),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundImage: _avatarProvider(),
                      backgroundColor: _green100,
                      child: (_avatarProvider() == null)
                          ? const Icon(Icons.person, size: 36, color: Colors.white)
                          : null,
                    ),
                    if (_isMine)
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Material(
                          color: _green700,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _changePhoto, // เปลี่ยนรูปอย่างเดียว
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(Icons.edit, size: 16, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _displayName,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: _green900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.alternate_email, size: 16, color: Colors.black54),
                          const SizedBox(width: 6),
                          Text(_displayUsername, style: const TextStyle(fontSize: 14, color: Colors.black87)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.phone_iphone, size: 16, color: Colors.black54),
                          const SizedBox(width: 6),
                          Text(_phoneNumber?.trim().isNotEmpty == true ? _phoneNumber! : '—',
                              style: const TextStyle(fontSize: 14, color: Colors.black87)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.email_outlined, size: 16, color: Colors.black54),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _user?.email ?? '—',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: Colors.black87),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (_isMine)
                  IconButton(
                    tooltip: 'Edit username & phone',
                    onPressed: _openEditUsernamePhoneSheet,
                    icon: const Icon(Icons.edit_note, color: Colors.black87),
                  ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 0, color: Color(0xFFE3F0E6)),
            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(child: _kvTile('User ID', profileId)),
                const SizedBox(width: 8),
                Expanded(child: _kvTile('First name', (_user?.firstName ?? '—'))),
                const SizedBox(width: 8),
                Expanded(child: _kvTile('Last name', (_user?.lastName ?? '—'))),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.medical_information_outlined),
                    label: const Text('Health'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _green900,
                      side: BorderSide(color: _green400),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _openAllergies,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.badge_outlined),
                    label: const Text('Roles'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _green900,
                      side: BorderSide(color: _green400),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _openRoles,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _kvTile(String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: _green050,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _green100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 14, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildError(String msg, {required VoidCallback onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Failed to load', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(msg, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }

  bool get _isMine {
    if (widget.userId != null && widget.userId!.isNotEmpty) return false;
    if ((widget.initialUsername ?? widget.initialAvatarUrl ?? widget.initialName) != null) return false;
    return true;
  }

  String get _displayName {
    final name = _user != null
        ? [(_user!.firstName ?? '').trim(), (_user!.lastName ?? '').trim()]
            .where((s) => s.isNotEmpty)
            .join(' ')
        : '-';
    return name.isNotEmpty ? name : '—';
  }

  String get _displayUsername {
    if (_usernameAlias != null && _usernameAlias!.trim().isNotEmpty) {
      return '@${_usernameAlias!.trim()}';
    }
    final email = _user?.email ?? '';
    if (email.isNotEmpty) {
      final local = email.split('@').first;
      return local.isNotEmpty ? '@$local' : email;
    }
    return '@—';
  }

  ImageProvider<Object>? _avatarProvider() {
    if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      return NetworkImage(_avatarUrl!);
    }
    return null;
  }

  Future<void> _goBackToPrevious() async {
    FocusScope.of(context).unfocus();
    if (await Navigator.of(context).maybePop()) return;
    await Navigator.of(context, rootNavigator: true).maybePop();
  }

  // -------- Edit username + phone --------
  Future<void> _openEditUsernamePhoneSheet() async {
    if (!_isMine) return;

    final usernameCtrl = TextEditingController(text: _usernameAlias ?? _deriveLocalFromEmail());
    final phoneCtrl    = TextEditingController(text: _phoneNumber ?? '');

    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Center(
            child: Container(
              width: MediaQuery.of(ctx).size.width * 0.92,
              margin: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _green100),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Edit Username & Phone', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: usernameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      prefixText: '@',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: _green700, foregroundColor: Colors.white),
                          onPressed: () {
                            Navigator.pop(ctx, {
                              'username': usernameCtrl.text.trim(),
                              'phone': phoneCtrl.text.trim(),
                            });
                          },
                          child: const Text('Save'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (result == null) return;

    await _saveProfileChanges(
      username: result['username'] ?? (_usernameAlias ?? ''),
      phone: result['phone'] ?? (_phoneNumber ?? ''),
      avatarUrl: '',
    );
  }

  // -------- เปลี่ยนรูปโปรไฟล์ --------
  Future<void> _changePhoto() async {
    if (!mounted) return;
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Choose profile picture', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _sampleAvatars.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8,
                ),
                itemBuilder: (context, index) {
                  final url = _sampleAvatars[index];
                  return InkWell(
                    onTap: () => Navigator.of(context).pop(url),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(url, fit: BoxFit.cover),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.link),
                  label: const Text('Use custom image URL'),
                  onPressed: () async {
                    final ctrl = TextEditingController();
                    final url = await showDialog<String>(
                      context: context,
                      builder: (dctx) {
                        return AlertDialog(
                          title: const Text('Enter image URL'),
                          content: TextField(
                            controller: ctrl,
                            decoration: const InputDecoration(hintText: 'https://...'),
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('Cancel')),
                            ElevatedButton(onPressed: () => Navigator.pop(dctx, ctrl.text.trim()), child: const Text('Use')),
                          ],
                        );
                      },
                    );
                    if (url != null && url.isNotEmpty) {
                      if (context.mounted) Navigator.of(context).pop(url);
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );

    if (selected == null || selected.isEmpty) return;

    await _saveProfileChanges(
      username: _usernameAlias ?? '',
      phone: _phoneNumber ?? '',
      avatarUrl: selected,
    );
  }

  Future<void> _saveProfileChanges({
    required String username,
    required String phone,
    required String avatarUrl,
  }) async {
    safeSetState(() {
      if (username.isNotEmpty) _usernameAlias = username;
      _phoneNumber = phone;
      if (avatarUrl.isNotEmpty) _avatarUrl = avatarUrl;
    });

    if (_isMine) {
      final sp = await SharedPreferences.getInstance();
      if (username.isNotEmpty) await sp.setString(_kAliasKey, _usernameAlias!);
      await sp.setString(_kPhoneKey, _phoneNumber ?? '');
      if (avatarUrl.isNotEmpty) await sp.setString(_kAvatarUrlKey, _avatarUrl!);
    }

    try {
      final base = AuthService.I.apiBase.endsWith('/')
          ? AuthService.I.apiBase.substring(0, AuthService.I.apiBase.length - 1)
          : AuthService.I.apiBase;
      final headers = AuthService.I
          .headers(extra: const {'Content-Type': 'application/json', 'Accept': 'application/json'});

      final payloadVariants = <Map<String, dynamic>>[
        {'username': username, 'phone': phone, 'avatarUrl': avatarUrl},
        {'userName': username, 'phoneNumber': phone, 'photoUrl': avatarUrl},
        {'alias': username, 'mobile': phone, 'avatar': avatarUrl},
      ];

      final endpoints = <Uri>[
        Uri.parse('$base/users/me'),
        Uri.parse('$base/users/profile/me'),
        Uri.parse('$base/profile'),
      ];

      bool ok = false;
      for (final uri in endpoints) {
        for (final body in payloadVariants) {
          try {
            final r = await http.patch(uri, headers: headers, body: jsonEncode(body))
                .timeout(const Duration(seconds: 10));
            if (r.statusCode >= 200 && r.statusCode < 300) { ok = true; break; }
            final r2 = await http.put(uri, headers: headers, body: jsonEncode(body))
                .timeout(const Duration(seconds: 10));
            if (r2.statusCode >= 200 && r2.statusCode < 300) { ok = true; break; }
          } catch (_) {}
        }
        if (ok) break;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Profile updated' : 'Saved locally. Server update failed.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
    }

    safeSetState(() {});
  }

  String _deriveLocalFromEmail() {
    final email = _user?.email ?? '';
    if (email.isNotEmpty) return email.split('@').first;
    return '';
  }

  Future<void> _logout() async {
    await AuthService.I.logout();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthGate(child: AppShell())),
      (route) => false,
    );
  }
}
