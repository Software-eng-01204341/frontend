import 'package:flutter/material.dart';
import 'app_colors.dart';

class HeaderSection extends StatelessWidget {
  final VoidCallback? onAvatarTap;
  final VoidCallback? onSettingsTap;
  const HeaderSection({super.key, this.onAvatarTap, this.onSettingsTap});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme; 
    return SafeArea(
      bottom: false,
      child: Container(
        height: 72,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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

            Expanded(
              child: Center(
                child: Text(
                  'Trending',  // <-- ข้อความที่คุณอยากแสดง
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepGreen,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),

            // KU/COM Logo
            Image.asset(
              'assets/images/KU.png',
              height: 45, 
              fit: BoxFit.contain,
            ),
          ],
        ),
      ),
    );
  }
}
