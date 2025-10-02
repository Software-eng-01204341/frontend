import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/event_eclair.dart';

class EventApi {
  EventApi({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? const String.fromEnvironment('API_BASE_URL', defaultValue: 'https://api.example.com');

  final http.Client _client;
  final String _baseUrl;

  Uri _u(String path) => Uri.parse('$_baseUrl$path');

  /// ดึงรายละเอียดงาน
  Future<EventDetail> fetchEvent(String id) async {
    // GET /events/:id
    final res = await _client.get(_u('/events/$id'));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final map = jsonDecode(res.body) as Map<String, dynamic>;
      return EventDetail.fromJson(map['data'] ?? map);
    }
    throw Exception('Fetch event failed [${res.statusCode}]');
  }

  /// สมัครแบบ Register Now -> กลับมาเป็น joined
  Future<RegistrationStatus> registerNow(String id) async {
    // POST /events/:id/register
    final res = await _client.post(_u('/events/$id/register'));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final map = jsonDecode(res.body);
      return regStatusFromString(map['status'] ?? 'joined');
    }
    throw Exception('Register failed [${res.statusCode}]');
  }

  /// ขอเข้าร่วม -> กลับมาเป็น awaitingConfirmation (หรือ joined หากอนุมัติอัตโนมัติ)
  Future<RegistrationStatus> requestJoin(String id) async {
    // POST /events/:id/request-join
    final res = await _client.post(_u('/events/$id/request-join'));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final map = jsonDecode(res.body);
      return regStatusFromString(map['status'] ?? 'awaiting_confirmation');
    }
    throw Exception('Request join failed [${res.statusCode}]');
  }

  /// ใช้กรณีอยาก refresh สถานะ
  Future<RegistrationStatus> getMyStatus(String id) async {
    // GET /events/:id/my-status
    final res = await _client.get(_u('/events/$id/my-status'));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final map = jsonDecode(res.body);
      return regStatusFromString(map['status'] ?? 'not_joined');
    }
    throw Exception('Get status failed [${res.statusCode}]');
  }
}
