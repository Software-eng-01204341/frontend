// lib/services/database_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import '../shared/paging.dart';
import '../models/post.dart';
import '../models/comment.dart';
import '../models/event.dart';
import '../models/user.dart';
import '../models/trend.dart';

class DatabaseService {
  final String baseUrl;
  final http.Client _client;
  DatabaseService({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? AuthService.I.base,
        _client = client ?? http.Client();

  Uri _buildUri(String path, Map<String, String?> qp) {
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final p = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$base$p').replace(queryParameters: {
      for (final e in qp.entries)
        if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
    });
  }

  Map<String, String> _headers([Map<String, String>? extra]) =>
      AuthService.I.headers(extra: extra);

  Future<http.Response> _get(Uri uri, {Map<String, String>? extra}) {
    return _client
        .get(uri, headers: _headers(extra))
        .timeout(const Duration(seconds: 12));
  }

  // ---------- Posts (main-webbase) ----------
  // GET /posts?limit=&cursor=
  Future<PagedResult<Post>> getPostsPage({int page = 1, int limit = 20}) async {
    final uri = _buildUri('/posts', {'limit': '$limit'});
    final res = await _get(uri);
    if (res.statusCode != 200) {
      throw HttpException('GET $uri -> ${res.statusCode}: ${res.body}');
    }
    final body = jsonDecode(res.body);
    final list = (body is Map<String, dynamic>)
        ? (body['items'] ?? body['Items'] ?? body['data']) as List<dynamic>
        : (body is List ? body : const []);
    final items = list
        .whereType<Map<String, dynamic>>()
        .map((j) => Post.fromJson(j))
        .toList();
    final String? next = (body is Map<String, dynamic>)
        ? (body['next_cursor'] ?? body['NextCursor'] ?? body['nextCursor'])?.toString()
        : null;
    return PagedResult(items: items, nextCursor: next);
  }

  Future<PagedResult<Post>> getPosts({
    String? q,
    List<String>? filters,
    String? category,
    String? role,
    String sort = 'recent',
    int limit = 20,
    String? cursor,
  }) async {
    // Map to /posts (filters not supported server-side; keep client-only)
    final uri = _buildUri('/posts', {
      'limit': '$limit',
      'cursor': cursor,
    });
    final res = await _get(uri, extra: const {'Accept': 'application/json'});
    if (res.statusCode != 200) {
      throw HttpException('GET $uri -> ${res.statusCode}: ${res.body}');
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (map['items'] ?? map['Items'] ?? map['data']) as List<dynamic>;
    final items = list.map((e) => Post.fromJson(e as Map<String, dynamic>)).toList();
    final next = (map['next_cursor'] ?? map['NextCursor'] ?? map['nextCursor'])?.toString();
    return PagedResult(items: items, nextCursor: next);
  }

  // ---------- Likes ----------
  // POST /likes { targetId, targetType: 'post' | 'comment' }
  Future<({bool liked, int likeCount})> toggleLike({
    required String targetId,
    required String targetType,
  }) async {
    final uri = _buildUri('/likes', {});
    final res = await _client
        .post(
          uri,
          headers: _headers(const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          }),
          body: jsonEncode({
            'targetId': targetId,
            'targetType': targetType,
          }),
        )
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw HttpException('POST $uri -> ${res.statusCode}: ${res.body}');
    }
    final m = jsonDecode(res.body) as Map<String, dynamic>;
    final liked = (m['liked']?.toString() == 'true');
    final likeCount = (m['likeCount'] is int)
        ? m['likeCount'] as int
        : int.tryParse('${m['likeCount']}') ?? 0;
    return (liked: liked, likeCount: likeCount);
  }

  // ---------- Comments ----------
  // GET /posts/:postId/comments?limit=&cursor=
  Future<PagedResult<Comment>> getComments({
    required String postId,
    int limit = 20,
    String? cursor,
  }) async {
    final uri = _buildUri('/posts/$postId/comments', {
      'limit': '$limit',
      'cursor': cursor,
    });
    final res = await _get(uri, extra: const {'Accept': 'application/json'});
    if (res.statusCode != 200) {
      throw HttpException('GET $uri -> ${res.statusCode}: ${res.body}');
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (map['comments'] ?? map['items'] ?? map['data']) as List<dynamic>;
    final items = list
        .whereType<Map<String, dynamic>>()
        .map((j) => Comment.fromJson(j))
        .toList();
    final next = (map['next_cursor'] ?? map['NextCursor'] ?? map['nextCursor'])?.toString();
    return PagedResult(items: items, nextCursor: next);
  }

  // POST /posts/:postId/comments { text }
  Future<Comment> addComment({
    required String postId,
    required String text,
  }) async {
    final uri = _buildUri('/posts/$postId/comments', {});
    final res = await _client
        .post(
          uri,
          headers: _headers(const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          }),
          body: jsonEncode({'text': text}),
        )
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 201) {
      throw HttpException('POST $uri -> ${res.statusCode}: ${res.body}');
    }
    final m = jsonDecode(res.body) as Map<String, dynamic>;
    return Comment.fromJson(m);
  }

  Future<PagedResult<Post>> searchHashtags({
    required String q,
    int limit = 20,
    String? cursor,
  }) async {
    // เช็กให้ตรงกับ backend ว่า endpoint ต้องเป็น /explore หรือ /Explore
    final uri = _buildUri('/Explore', {
      'q': q,
      'limit': '$limit',
      'cursor': cursor,
    });
    return _getPaged(uri, (j) => Post.fromJson(j));
  }

  Future<PagedResult<AppEvent>> getEvents({
    String? q,
    List<String>? filters,
    String? category,
    String? role,
    String sort = 'recent',
    int limit = 20,
    String? cursor,
  }) async {
    // Backend returns array (no paging). Wrap as single page.
    final list = await getEventsFiberList();
    return PagedResult(items: list, nextCursor: null);
  }

  Future<PagedResult<T>> _getPaged<T>(
      Uri uri, T Function(Map<String, dynamic>) fromJson) async {
    // log ให้เห็นชัด ๆ
    // ignore: avoid_print
    print('GET $uri');
    final res = await _get(uri, extra: const {'Accept': 'application/json'});

    if (res.statusCode != 200) {
      throw HttpException('GET $uri -> ${res.statusCode}: ${res.body}');
    }

    final map = jsonDecode(res.body) as Map<String, dynamic>;
    // ปรับ key ให้ตรง backend: 'items' vs 'data'
    final list = (map['items'] ?? map['data']) as List<dynamic>;
    final items =
        list.map((e) => fromJson(e as Map<String, dynamic>)).toList();
    final next = (map['nextCursor'] ?? map['next_cursor']) as String?;
    return PagedResult(items: items, nextCursor: next);
  }

  // ---------- Trends (centralized) ----------
  Future<TrendsResponse> getTrends({
    required String location,
    required String category,
    String? cursor,
    int limit = 20,
  }) async {
    final b = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final uri = Uri.parse('$b/trends').replace(queryParameters: {
      'location': location,
      'category': category,
      'limit': '$limit',
      if (cursor != null) 'cursor': cursor,
    });

    try {
      final resp = await _client
          .get(uri, headers: _headers(const {'Accept': 'application/json'}))
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final items = (data['items'] as List)
            .map((e) => TrendItem.fromJson(e as Map<String, dynamic>))
            .toList();
        final next = data['nextCursor'] as String?;
        return TrendsResponse(items: items, nextCursor: next);
      }
      return _mockTrends(location: location, category: category, cursor: cursor, limit: limit);
    } catch (_) {
      return _mockTrends(location: location, category: category, cursor: cursor, limit: limit);
    }
  }

  TrendsResponse _mockTrends({
    required String location,
    required String category,
    String? cursor,
    int limit = 20,
  }) {
    final seeds = <Map<String, dynamic>>[
      {'title':'#ELLE80thxNuNew','postCount':83000,'context':'Trending'},
      {'title':'CHAWARIN AT ELLE PARTY','postCount':76900,'context':'Trending'},
      {'title':'#TEASER_BAMBAMXTIMETHAI','postCount':152000,'context':'Trending'},
      {'title':'#Givenchy','postCount':15400,'context':'Trending'},
      {'title':'#BUSSINGJAPANEP6','postCount':440000,'context':'Trending'},
      {'title':'#MillexPerthSanta','postCount':753000,'context':'Trending'},
      {'title':'#Tpop','postCount':92000,'context':'Trending'},
      {'title':'#Blackpink','postCount':215000,'context':'Trending'},
      {'title':'#KinnPorsche','postCount':128000,'context':'Trending'},
      {'title':'#Ninew','postCount':56000,'context':'Trending'},
      {'title':'#GMMTV2025','postCount':301000,'context':'Trending'},
      {'title':'#LISA','postCount':580000,'context':'Trending'},
      {'title':'#Bangkok','postCount':64000,'context':'Trending'},
      {'title':'#MetGala','postCount':442000,'context':'Trending'},
      {'title':'#SEA Games','postCount':101000,'context':'Trending'},
      {'title':'#PremierLeague','postCount':390000,'context':'Trending'},
      {'title':'#ThailandElection','postCount':88000,'context':'Trending'},
      {'title':'#AI','postCount':225000,'context':'Trending'},
      {'title':'#Flutter','postCount':36000,'context':'Trending'},
      {'title':'#DartLang','postCount':21000,'context':'Trending'},
      {'title':'#UIUX','postCount':15100,'context':'Trending'},
    ];

    final list = List<TrendItem>.generate(seeds.length, (i) {
      final m = seeds[i];
      final ctx = (m['context'] as String?) ?? 'Trending in $location';
      return TrendItem(
        title: m['title'] as String,
        rank: i + 1,
        postCount: m['postCount'] as int?,
        context: ctx.replaceAll('Trending in Thailand', 'Trending in $location'),
      );
    });

    final start = int.tryParse(cursor ?? '0') ?? 0;
    final end = (start + limit).clamp(0, list.length);
    final pageItems = list.sublist(start, end);
    final next = end < list.length ? '$end' : null;

    return TrendsResponse(items: pageItems, nextCursor: next);
  }

  // ---------- Users ----------
  Future<Map<String, dynamic>> getMeFiber() async {
    final uri = _buildUri('/users/myprofile', {});

    final res = await _get(uri);

    if (res.statusCode != 200) {
      throw HttpException('GET $uri -> ${res.statusCode}: ${res.body}');
    }

    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ---------- Memberships ----------
  // No direct endpoint to list memberships by user. Derive from my profile.
  Future<List<Map<String, dynamic>>> getMyMembershipsFiber({String active = 'true'}) async {
    final prof = await getMeFiber();
    final mems = (prof['memberships'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    // Normalize to { org_path, position_key, active }
    return mems.map((m) {
      final orgPath = (m['org_unit']?['org_path'] ?? m['org']?['org_path'] ?? m['org_path'])?.toString();
      final posKey  = (m['position']?['key'] ?? m['position_key'])?.toString();
      final id = '${orgPath ?? ''}::${posKey ?? ''}';
      return {
        '_id': id,
        'org_path': orgPath ?? '',
        'position_key': posKey ?? '',
        'active': true,
      };
    }).toList();
  }

  // ---------- Org units ----------
  // GET /org/units/tree?start=&depth=&lang=
  Future<List<Map<String, dynamic>>> getOrgTreeFiber({String? start, int? depth, String? lang}) async {
    final qp = <String, String>{};
    if (start != null && start.isNotEmpty) qp['start'] = start;
    if (depth != null && depth > 0) qp['depth'] = '$depth';
    if (lang != null && lang.isNotEmpty) qp['lang'] = lang;
    final uri = _buildUri('/org/units/tree', qp);
    final res = await _get(uri);
    if (res.statusCode != 200) {
      throw HttpException('GET $uri -> ${res.statusCode}: ${res.body}');
    }
    final data = jsonDecode(res.body);
    if (data is! List) return const <Map<String, dynamic>>[];
    return data.map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  // ---------- Posts (Fiber) ----------
  // POST /posts (CreatePostDTO)
  Future<Map<String, dynamic>> createPostFiber({
    required String uid, // kept for callers; not sent
    required String name, // kept for callers; not sent
    required String username, // kept; not sent
    required String message,
    Map<String, dynamic>? postedAs, // { org_path, position_key, label? }
    Map<String, dynamic>? visibility, // { access, audience? }
    String? orgOfContent,
    String? status,
  }) async {
    final uri = _buildUri('/posts', {});
    final body = <String, dynamic>{
      'postText': message,
      if (postedAs != null) 'postAs': {
        'org_path': postedAs['org_path'],
        'position_key': postedAs['position_key'],
        if (postedAs['label'] != null) 'label': postedAs['label'],
      },
      'visibility': {
        'access': (visibility?['access'] ?? 'public'),
        if (visibility?['audience'] != null) 'audience': visibility!['audience'],
      },
      if (orgOfContent != null && orgOfContent.isNotEmpty) 'org_of_content': orgOfContent,
    };
    final res = await _client
        .post(uri, headers: _headers(const {'Content-Type': 'application/json', 'Accept': 'application/json'}), body: jsonEncode(body))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 201) {
      throw HttpException('POST $uri -> ${res.statusCode}: ${res.body}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // GET /users/profile/:id  (id is Mongo ObjectID string)
  Future<Map<String, dynamic>> getUserByObjectIdFiber(String objectId) async {
    final uri = _buildUri('/users/profile/${Uri.encodeComponent(objectId)}', {});

    final res = await _get(uri);

    if (res.statusCode != 200) {
      throw HttpException('GET $uri -> ${res.statusCode}: ${res.body}');
    }

    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  // ---------- Events (main-webbase direct list) ----------
  // GET /event -> [ { event: {...}, schedules: [...] }, ... ]
  Future<List<AppEvent>> getEventsFiberList() async {
    final uri = _buildUri('/event', {});
    final res = await _get(uri);
    if (res.statusCode != 200) {
      throw HttpException('GET $uri -> ${res.statusCode}: ${res.body}');
    }
    final data = jsonDecode(res.body);
    if (data is! List) {
      throw const HttpException('Unexpected response shape for /event');
    }

    DateTime? _parseTime(dynamic v) {
      if (v == null) return null;
      if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
      final s = v.toString();
      return DateTime.tryParse(s);
    }

    String? _str(dynamic v) => v == null ? null : v.toString();

    final items = <AppEvent>[];
    for (final e in data) {
      if (e is! Map) continue;
      final ev = e['event'] as Map<String, dynamic>?;
      final schedules = (e['schedules'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      if (ev == null) continue;

      // pick first schedule (if exists) as primary time/location
      DateTime start = DateTime.now();
      DateTime? end;
      String? loc;
      if (schedules.isNotEmpty) {
        final s0 = schedules.first;
        start = _parseTime(s0['time_start']) ?? start;
        end = _parseTime(s0['time_end']);
        loc = _str(s0['location']);
      }

      final postedAs = (ev['posted_as'] as Map?)?.cast<String, dynamic>();
      final postedLabel = (postedAs?['label'] ?? postedAs?['tag'] ?? postedAs?['position_key'])?.toString();

      items.add(AppEvent(
        id: _str(ev['id']) ?? _str(ev['_id']) ?? '',
        title: _str(ev['topic']) ?? '(untitled)',
        description: _str(ev['description']),
        category: null,
        role: postedLabel, // show organizer role/tag on card chips
        location: loc,
        startTime: start,
        endTime: end,
        imageUrl: null,
        organizer: _str(ev['org_of_content']),
        isFree: null,
        likeCount: null,
      ));
    }

    return items;
  }
}
