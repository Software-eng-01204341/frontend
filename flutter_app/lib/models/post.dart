// lib/models/post.dart
class Post {
  final String id;                   // "_id"
  final String userId;               // "user_id"
  final String profilePic;           // "profile pic" or "profile_pic"
  final String username;             // "username"
  final String category;             // first category if array, or string
  final String message;              // "message"
  final int likeCount;               // parse from int or string
  final int comment;                 // default 0 if missing
  final bool isLiked;                // whether current user liked
  final List<String> authorRoles;    // from "author_roles" or "Roles"
  final List<String> visibilityRoles;// from "visibility_roles" (string/array)
  final DateTime timeStamp;          // from "time_stamp" or "Date"

  // ✅ NEW: optional media
  final String? picture;             // first image (for quick access)
  final String? video;               // first video (for quick access)
  final List<String> images;         // all images
  final List<String> videos;         // all videos

  const Post({
    required this.id,
    required this.userId,
    required this.profilePic,
    required this.username,
    required this.category,
    required this.message,
    required this.likeCount,
    required this.comment,
    this.isLiked = false,
    required this.authorRoles,
    required this.visibilityRoles,
    required this.timeStamp,
    this.picture,
    this.video,
    this.images = const [],
    this.videos = const [],
  });

  static String _readId(dynamic v) {
    if (v is String) return v;
    if (v is Map && v[r'$oid'] != null) return v[r'$oid'].toString();
    return v?.toString() ?? '';
  }

  static int _toInt(dynamic v, [int fallback = 0]) {
    if (v is int) return v;
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }

  static DateTime _readDate(dynamic v) {
    if (v == null) return DateTime.now();
    if (v is String) return DateTime.tryParse(v)?.toLocal() ?? DateTime.now();
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is Map && v[r'$date'] != null) {
      final d = v[r'$date'];
      if (d is String) return DateTime.tryParse(d)?.toLocal() ?? DateTime.now();
      if (d is int) return DateTime.fromMillisecondsSinceEpoch(d);
    }
    return DateTime.now();
  }

  static List<String> _toStringList(dynamic v) {
    if (v is List) return v.map((e) => e.toString()).toList();
    if (v == null) return const [];
    return [v.toString()];
  }

  static String _firstCategory(dynamic v) {
    if (v is List && v.isNotEmpty) return v.first.toString();
    if (v is String) return v;
    return '';
  }

  static String? _readMediaFirst(dynamic j, List<String> keys) {
    for (final k in keys) {
      final v = (j as Map<String, dynamic>)[k];
      if (v == null) continue;
      if (v is String && v.trim().isNotEmpty) return v.trim();
      if (v is List && v.isNotEmpty) return v.first.toString();
    }
    return null;
  }

  static bool _looksImage(String url) =>
      RegExp(r"\.(png|jpe?g|gif|webp|bmp|svg)(\?.*)?", caseSensitive: false).hasMatch(url);
  static bool _looksVideo(String url) =>
      RegExp(r"\.(mp4|mov|webm|mkv|avi|m3u8|m4v)(\?.*)?", caseSensitive: false).hasMatch(url);

  factory Post.fromJson(Map<String, dynamic> j) {
    final authorRolesRaw = j['author_roles'] ?? j['Roles'];
    final visibilityRaw  = j['visibility_roles'];
    final profile        = j['profile_pic'] ?? j['profile pic'];
    // Support new backend field names
    final dateRaw        = j['created_at'] ?? j['timestamp'] ?? j['time_stamp'] ?? j['Date'];

    // posted_as -> derive label for display if available
    String? postedAsLabel() {
      final pa = j['posted_as'];
      if (pa is Map<String, dynamic>) {
        final lbl = (pa['label'] ?? pa['tag'])?.toString();
        if (lbl != null && lbl.trim().isNotEmpty) return lbl.trim();
        final pk = pa['position_key']?.toString();
        final op = pa['org_path']?.toString();
        if ((pk != null && pk.isNotEmpty) || (op != null && op.isNotEmpty)) {
          if (pk != null && pk.isNotEmpty && op != null && op.isNotEmpty) {
            return '$pk • $op';
          }
          return (pk ?? op)!;
        }
      }
      // Fallback: some feeds carry a simple tag/tags field
      final tag = j['tag'];
      if (tag is String && tag.trim().isNotEmpty) return tag.trim();
      final tags = j['tags'];
      if (tags is List && tags.isNotEmpty) return tags.first.toString();
      return null;
    }
    final postedAs = postedAsLabel();

    // ✅ Read explicit single media fields only (avoid mixing with generic 'media')
    final pictureSingle = _readMediaFirst(j, ['picture', 'image', 'photo']);
    final videoSingle   = _readMediaFirst(j, ['video', 'video_url', 'media_video']);

    // Gather all images/videos into arrays (prefer 'media' if present)
    final imgs = <String>[];
    final vids = <String>[];
    final media = j['media'];
    if (media is List) {
      for (final m in media) {
        if (m == null) continue;
        final s = m.toString().trim();
        if (s.isEmpty) continue;
        if (_looksImage(s)) {
          imgs.add(s);
        } else if (_looksVideo(s)) vids.add(s);
      }
    }
    // Fallback to single fields if lists are empty
    if (imgs.isEmpty && pictureSingle != null) imgs.add(pictureSingle);
    if (vids.isEmpty && videoSingle != null) vids.add(videoSingle);

    return Post(
      id: _readId(j['_id']),
      userId: (j['user_id'] ?? j['uid'] ?? '').toString(),
      profilePic: (profile ?? '').toString(),
      username: (j['username'] ?? j['name'] ?? j['uid'] ?? '').toString(),
      category: _firstCategory(j['category']),
      message: (j['message'] ?? j['post_text'] ?? j['postText'] ?? '').toString(),
      likeCount: _toInt(j['like_count'] ?? j['likes']),
      comment: _toInt(j['comment'] ?? j['comment_count']),
      isLiked: ((j['is_liked'] ?? j['liked'])?.toString() == 'true'),
      authorRoles: postedAs != null
          ? <String>[postedAs]
          : (_toStringList(authorRolesRaw).isNotEmpty
              ? _toStringList(authorRolesRaw)
              : _toStringList(j['tag'] ?? j['tags'])),
      visibilityRoles: _toStringList(visibilityRaw),
      timeStamp: _readDate(dateRaw),
      picture: imgs.isNotEmpty ? imgs.first : null,
      video: vids.isNotEmpty ? vids.first : null,
      images: imgs,
      videos: vids,
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'user_id': userId,
        'profile_pic': profilePic,
        'username': username,
        'category': category,
        'message': message,
        'like_count': likeCount,
        'comment': comment,
        'author_roles': authorRoles,
        'visibility_roles': visibilityRoles,
        'time_stamp': timeStamp.toIso8601String(),
        if (picture != null) 'picture': picture,
        if (video != null) 'video': video,
      };
}
