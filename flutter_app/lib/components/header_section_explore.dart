// lib/components/header_section_explore.dart
import 'package:flutter/material.dart';
import 'search_bar.dart';

class HeaderSectionExplore extends StatelessWidget {
  final VoidCallback? onAvatarTap;

  // โหมดทำงานของ search
  final bool searchEditable;                 // true = เปิดคีย์บอร์ด, false = readOnly
  final VoidCallback? onSearchTap;           // แตะ search ในโหมด readOnly
  final TextEditingController? controller;   // ใช้ตอนโหมด editable
  final ValueChanged<String>? onSubmitted;   // กดค้นหาบนคีย์บอร์ด
  final VoidCallback? onCancel;              // กด Cancel (โชว์เฉพาะโหมด editable)

  const HeaderSectionExplore({
    super.key,
    this.onAvatarTap,
    this.searchEditable = false,
    this.onSearchTap,
    this.controller,
    this.onSubmitted,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Avatar
            GestureDetector(
              onTap: onAvatarTap,
              child: const CircleAvatar(
                radius: 20,
                backgroundImage: NetworkImage('https://i.pravatar.cc/150?img=3'),
              ),
            ),

            const SizedBox(width: 12),

            // Search
            Expanded(
              child: SizedBox(
                height: 36, // สูงพอดี ไม่เท่า avatar
                child: SearchBarField(
                  controller: controller,
                  hintText: 'Search',
                  readOnly: !searchEditable,
                  onTap: searchEditable ? null : onSearchTap, // โหมด Explore → แตะเพื่อไปหน้า search
                  onSubmitted: onSubmitted,                   // โหมด Search → submit แล้วค้นหา
                ),
              ),
            ),

            const SizedBox(width: 12),

            // โหมด Search: ปุ่ม Cancel
            if (searchEditable && onCancel != null)
              TextButton(onPressed: onCancel, child: const Text('Cancel'))
            else
              Image.asset('assets/images/KU.png', height: 45, fit: BoxFit.contain),
          ],
        ),
      ),
    );
  }
}
