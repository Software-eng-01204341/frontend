import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../components/app_colors.dart';
import '../components/header_section.dart';
import '../components/post_card.dart';
import '../models/post.dart';
import 'profile/profile_page.dart';
import 'post_detail.dart';
import '../services/database_service.dart';
import '../models/event.dart';
import 'event/event_details_page.dart';
import 'explore/hashtag_feed_page.dart';

import '../components/filter_pill.dart';
import '../components/filter_sheet.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Service bound to configured base; DatabaseService appends /api
  late final DatabaseService _db = DatabaseService();

  // Paging state
  bool _loading = true;
  bool _fetchingMore = false;
  String? _nextCursor; // holds next page number as string

  List<Post> _posts = [];

  // Incoming events slider data
  bool _loadingEvents = true;
  List<AppEvent> _events = [];

  // Greeting
  String? _firstName;

  // Filters (structure preserved)
  final String _query = '';
  final Set<String> _chipIds = <String>{};
  final String _categoryId = 'all';
  final String _roleId = 'any';

  final _scroll = ScrollController();
  // Page indicator for events slider
  late final PageController _evCtrl = PageController(viewportFraction: 0.86);
  int _evIndex = 0;

  // Like/Comment state (optimistic)
  final Set<String> _likedIds = {};
  final Map<String, int> _likeCounts = {};
  final Map<String, int> _commentCounts = {};
  // Prevent overlapping like requests per post
  final Set<String> _liking = {};
  int _likeCountOf(Post p) => _likeCounts[p.id] ?? p.likeCount;
  int _commentCountOf(Post p) => _commentCounts[p.id] ?? p.comment;

  static const int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
    _loadIncomingEvents();
    _loadMyName();
    _scroll.addListener(_maybeLoadMore);
  }

  @override
  void dispose() {
    _scroll.removeListener(_maybeLoadMore);
    _scroll.dispose();
    _evCtrl.dispose();
    super.dispose();
  }

  // ---------- API calls ----------
  Future<void> _loadFirstPage() async {
    setState(() => _loading = true);

    try {
      final page = await _db.getPosts(limit: _pageSize);
      setState(() {
        _posts = page.items;
        _nextCursor = page.nextCursor;
        _loading = false;
        for (final p in _posts) {
          _likeCounts[p.id] = p.likeCount;
          _commentCounts[p.id] = p.comment;
          if (p.isLiked) _likedIds.add(p.id);
        }
      });
      // Enrich display names asynchronously
      _enrichUserNamesFor(_posts);
    } catch (e) {
      setState(() {
        _posts = [];
        _nextCursor = null;
        _loading = false;
      });
      _showSnack('Failed to load posts');
    }
  }

  Future<void> _loadMore() async {
    if (_fetchingMore || _nextCursor == null) return;
    setState(() => _fetchingMore = true);

    try {
      final page = await _db.getPosts(limit: _pageSize, cursor: _nextCursor);
      setState(() {
        _posts.addAll(page.items);
        _nextCursor = page.nextCursor;
        _fetchingMore = false;
        for (final p in page.items) {
          _likeCounts[p.id] = p.likeCount;
          _commentCounts[p.id] = p.comment;
          if (p.isLiked) _likedIds.add(p.id);
        }
      });
      // Enrich just the appended items
      _enrichUserNamesFor(page.items);
    } catch (e) {
      setState(() => _fetchingMore = false);
      _showSnack('Failed to load more');
    }
  }

  Future<void> _onRefresh() async {
    await Future.wait([
      _loadFirstPage(),
      _loadIncomingEvents(),
    ]);
  }

  Future<void> _loadIncomingEvents() async {
    try {
      final list = await _db.getEventsFiberList();
      // Keep upcoming (today forward), sort by start time, take up to 10
      final now = DateTime.now();
      final upcoming = list
          .where((e) => e.startTime.isAfter(now.subtract(const Duration(days: 1))))
          .toList()
        ..sort((a, b) => a.startTime.compareTo(b.startTime));
      setState(() {
        _events = upcoming.take(10).toList();
        _loadingEvents = false;
      });
    } catch (_) {
      setState(() {
        _events = const <AppEvent>[];
        _loadingEvents = false;
      });
    }
  }

  Future<void> _loadMyName() async {
    try {
      final me = await _db.getMeFiber();
      final f = (me['firstname'] ?? me['firstName'] ?? '').toString().trim();
      final l = (me['lastname'] ?? me['lastName'] ?? '').toString().trim();
      final full = [f, l].where((s) => s.isNotEmpty).join(' ').trim();
      if (!mounted) return;
      if (full.isNotEmpty) setState(() => _firstName = full);
    } catch (_) {
      // ignore
    }
  }

  void _maybeLoadMore() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      _loadMore();
    }
  }

  // Replace uid/username with full name fetched from profile API
  Future<void> _enrichUserNamesFor(List<Post> items) async {
    final hex24 = RegExp(r'^[a-fA-F0-9]{24}$');
    final ids = <String>{
      for (final p in items)
        if (p.userId.isNotEmpty && hex24.hasMatch(p.userId)) p.userId,
    };
    if (ids.isEmpty) return;
    final Map<String, String> nameById = {};
    for (final id in ids) {
      try {
        final prof = await _db.getUserByObjectIdFiber(id);
        final first = (prof['firstname'] ?? prof['firstName'] ?? '').toString();
        final last = (prof['lastname'] ?? prof['lastName'] ?? '').toString();
        final full = [first, last].where((s) => s.isNotEmpty).join(' ').trim();
        if (full.isNotEmpty) nameById[id] = full;
      } catch (_) {
        // ignore per-user failures
      }
    }
    if (nameById.isEmpty) return;
    if (!mounted) return;
    setState(() {
      _posts = _posts.map((p) {
        final nm = nameById[p.userId];
        if (nm == null) return p;
        return Post(
          id: p.id,
          userId: p.userId,
          profilePic: p.profilePic,
          username: nm,
          category: p.category,
          message: p.message,
          likeCount: p.likeCount,
          comment: p.comment,
          isLiked: p.isLiked,
          authorRoles: p.authorRoles,
          visibilityRoles: p.visibilityRoles,
          timeStamp: p.timeStamp,
          picture: p.picture,
          video: p.video,
          images: p.images,
          videos: p.videos,
        );
      }).toList();
    });
  }

  // ---------- Like/Comment actions (use API with optimistic UI) ----------
  void _toggleLike(Post p) async {
    if (_liking.contains(p.id)) return; // in-flight guard
    _liking.add(p.id);
    final prevLiked = _likedIds.contains(p.id);
    final prevCount = _likeCounts[p.id] ?? p.likeCount;

    // optimistic toggle
    setState(() {
      if (prevLiked) {
        _likedIds.remove(p.id);
        _likeCounts[p.id] = math.max(0, prevCount - 1);
      } else {
        _likedIds.add(p.id);
        _likeCounts[p.id] = prevCount + 1;
      }
    });

    try {
      final r = await _db.toggleLike(targetId: p.id, targetType: 'post');
      setState(() {
        if (r.liked) {
          _likedIds.add(p.id);
        } else {
          _likedIds.remove(p.id);
        }
        _likeCounts[p.id] = r.likeCount;
      });
    } catch (_) {
      // rollback on failure
      setState(() {
        if (prevLiked) {
          _likedIds.add(p.id);
        } else {
          _likedIds.remove(p.id);
        }
        _likeCounts[p.id] = prevCount;
      });
      _showSnack('Failed to update like');
    } finally {
      _liking.remove(p.id);
    }
  }

  void _openComments(Post p) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PostPage(post: p)),
    );
  }

  // ---------- UI ----------
  void _showSnack(String msg) {
    final m = ScaffoldMessenger.maybeOf(context);
    m?.hideCurrentSnackBar();
    m?.showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Widget _buildEmptyBody() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          SizedBox(height: 120),
          Center(child: Text('No posts. Pull to refresh.')),
          SizedBox(height: 100),
        ],
      ),
    );
  }

  // ---------- Incoming events slider ----------
  Widget _incomingEventsSection(BuildContext context) {
    if (_loadingEvents) {
      return SizedBox(
        height: 140,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          scrollDirection: Axis.horizontal,
          itemBuilder: (_, __) => _eventSkeletonCard(),
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemCount: 3,
        ),
      );
    }
    if (_events.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 140,
          child: PageView.builder(
            controller: _evCtrl,
            onPageChanged: (i) => setState(() => _evIndex = i),
            itemCount: _events.length,
            itemBuilder: (context, i) {
              final w = MediaQuery.of(context).size.width;
              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
                child: _eventCard(context, _events[i], width: w * 0.86),
              );
            },
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_events.length, (i) {
            final active = i == _evIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: active ? 12 : 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: active ? Colors.black45 : Colors.black26,
                borderRadius: BorderRadius.circular(8),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _eventSkeletonCard() {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Row(
        children: [
          Container(
            width: 120,
            height: 100,
            margin: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(12)),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 14, width: 140, decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(6))),
                  const SizedBox(height: 6),
                  Container(height: 10, width: 90, decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(6))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _eventCard(BuildContext context, AppEvent e, {double? width}) {
    final img = (e.imageUrl ?? '').trim();
    final date = _formatEventDate(e.startTime, e.endTime);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EventDetailPage.fromListItem(event: e),
          ),
        );
      },
      child: Container(
        width: width ?? 280,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 120,
                  height: 100,
                  child: img.isEmpty
                      ? Image.asset('assets/images/event_image.png', fit: BoxFit.cover)
                      : Image.network(img, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Image.asset('assets/images/event_image.png', fit: BoxFit.cover)),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.event, size: 14, color: Colors.black54),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            date,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: Colors.black54),
                          ),
                        ),
                      ],
                    ),
                    if ((e.location ?? '').isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 14, color: Colors.black54),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              e.location!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: Colors.black54),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  String _formatEventDate(DateTime start, DateTime? end) {
    final d = '${start.day.toString().padLeft(2, '0')}/${start.month.toString().padLeft(2, '0')}/${start.year}';
    if (end == null) return d;
    final sameDay = start.year == end.year && start.month == end.month && start.day == end.day;
    if (sameDay) return d;
    final d2 = '${end.day.toString().padLeft(2, '0')}/${end.month.toString().padLeft(2, '0')}/${end.year}';
    return '$d - $d2';
  }

  @override
  Widget build(BuildContext context) {
    final header = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        HeaderSection(
          greenBackground: true,
          greetingName: _firstName,
          onAvatarTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfilePage()),
            );
          },
          onSettingsTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfilePage()),
            );
          },
        ),
        const SizedBox(height: 12), // extra space below header
        // Incoming events slider under the header
        _incomingEventsSection(context),
        // Filter row moved below incoming events, smaller card
        Material(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.dynamic_feed_rounded, size: 18, color: Colors.black87),
                    SizedBox(width: 6),
                    Text('Your Feed', style: TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
                FilterPill(
                  label: 'filter',
                  leading: Icons.filter_list,
                  selected: false,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  onTap: () async {
                    final result = await showModalBottomSheet<FilterSheetResult>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => FilterBottomSheet(
                        loadFilters: mockLoadFilters, // keep structure; no-op
                        initial: const FilterSheetResult(
                          facultyIds: <String>{}, 
                          clubIds: <String>{}, 
                          categoryIds: <String>{},
                        ),
                      ),
                    );

                    if (result != null) {
                      // Keep state structure; apply to API later
                      // setState(() { ... });
                      // _loadFirstPage();
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );

    Widget postsList;
    if (_loading) {
      postsList = const Center(child: CircularProgressIndicator());
    } else if (_posts.isEmpty) {
      postsList = ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          _buildEmptyBody(),
          const SizedBox(height: 100),
        ],
      );
    } else {
      postsList = ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: _posts.length + 1,
        itemBuilder: (context, i) {
          if (i == _posts.length) {
            if (_fetchingMore) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return const SizedBox(height: 16);
          }

          final p = _posts[i];
          final liked = _likedIds.contains(p.id);
          final likes = _likeCounts[p.id] ?? p.likeCount;
          final comments = _commentCounts[p.id] ?? p.comment;

          return PostCard(
            post: p,
            isLiked: liked,
            likeCount: likes,
            commentCount: comments,
            onToggleLike: () => _toggleLike(p),
            onCommentTap: () => _openComments(p),
            onCardTap: () => _openComments(p),
            onHashtagTap: (tag) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => HashtagFeedPage(hashtag: tag)),
              );
            },
            onAvatarTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfilePage(
                    userId: p.userId.isNotEmpty ? p.userId : null,
                    initialUsername: p.username,
                    initialName: null,
                    initialAvatarUrl: p.profilePic,
                    initialBio: null,
                  ),
                ),
              );
            },
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          header,
          Expanded(
            child: RefreshIndicator(
              onRefresh: _onRefresh,
              child: postsList,
            ),
          ),
        ],
      ),
    );
  }
}
