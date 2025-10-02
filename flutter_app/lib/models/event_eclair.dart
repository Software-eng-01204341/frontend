import 'package:flutter/material.dart';

/// --- Enums ที่ใช้ควบคุมปุ่ม ---
enum RegistrationMode { registerNow, requestToJoin }
enum RegistrationStatus { notJoined, awaitingConfirmation, joined }

RegistrationMode regModeFromString(String s) {
  switch (s.toLowerCase()) {
    case 'request_to_join':
    case 'request':
      return RegistrationMode.requestToJoin;
    default:
      return RegistrationMode.registerNow;
  }
}

RegistrationStatus regStatusFromString(String s) {
  switch (s.toLowerCase()) {
    case 'awaiting_confirmation':
    case 'awaiting':
      return RegistrationStatus.awaitingConfirmation;
    case 'joined':
      return RegistrationStatus.joined;
    default:
      return RegistrationStatus.notJoined;
  }
}

/// --- ตารางเวลาย่อยของงาน ---
class EventSchedule {
  final String dateLabel;   // เช่น "1 JAN"
  final String timeRange;   // เช่น "9:00-12:00"
  EventSchedule({required this.dateLabel, required this.timeRange});

  factory EventSchedule.fromJson(Map<String, dynamic> j) => EventSchedule(
        dateLabel: j['dateLabel'] ?? '',
        timeRange: j['timeRange'] ?? '',
      );

  Map<String, dynamic> toJson() =>
      {'dateLabel': dateLabel, 'timeRange': timeRange};
}

/// --- ข้อมูล Event หลัก ---
class EventDetail {
  final String id;
  final String title;                // Freshy 2025
  final String dateHeader;           // 1 JAN (หัวมุมซ้ายบน)
  final String location;             // สนาม...
  final String host;                 // ผู้จัด : CPSK
  final String coverImage;           // url โปสเตอร์
  final List<String> categories;     // [Activity]
  final List<EventSchedule> slots;   // ตารางวัน/เวลา
  final List<String> availableFor;   // ['Freshman', 'ECON']
  final String description;          // รายละเอียดสั้น
  final RegistrationMode regMode;    // registerNow / requestToJoin
  final RegistrationStatus myStatus; // notJoined / awaitingConfirmation / joined

  const EventDetail({
    required this.id,
    required this.title,
    required this.dateHeader,
    required this.location,
    required this.host,
    required this.coverImage,
    required this.categories,
    required this.slots,
    required this.availableFor,
    required this.description,
    required this.regMode,
    required this.myStatus,
  });

  factory EventDetail.fromJson(Map<String, dynamic> j) {
    return EventDetail(
      id: j['id'].toString(),
      title: j['title'] ?? '',
      dateHeader: j['dateHeader'] ?? '',
      location: j['location'] ?? '',
      host: j['host'] ?? '',
      coverImage: j['coverImage'] ?? '',
      categories: (j['categories'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      slots: (j['slots'] as List<dynamic>? ?? [])
          .map((e) => EventSchedule.fromJson(e))
          .toList(),
      availableFor: (j['availableFor'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      description: j['description'] ?? '',
      regMode: regModeFromString(j['regMode'] ?? 'register_now'),
      myStatus: regStatusFromString(j['myStatus'] ?? 'not_joined'),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dateHeader': dateHeader,
        'location': location,
        'host': host,
        'coverImage': coverImage,
        'categories': categories,
        'slots': slots.map((e) => e.toJson()).toList(),
        'availableFor': availableFor,
        'description': description,
        'regMode': regMode.name,
        'myStatus': myStatus.name,
      };

  EventDetail copyWith({
    RegistrationStatus? myStatus,
  }) {
    return EventDetail(
      id: id,
      title: title,
      dateHeader: dateHeader,
      location: location,
      host: host,
      coverImage: coverImage,
      categories: categories,
      slots: slots,
      availableFor: availableFor,
      description: description,
      regMode: regMode,
      myStatus: myStatus ?? this.myStatus,
    );
  }
}
