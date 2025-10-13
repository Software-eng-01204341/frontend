// lib/pages/event/participants_page.dart
import 'package:flutter/material.dart';
import '../../services/database_service.dart';

class ParticipantsPage extends StatefulWidget {
  final String eventId;
  const ParticipantsPage({super.key, required this.eventId});

  @override
  State<ParticipantsPage> createState() => _ParticipantsPageState();
}

class _ParticipantsPageState extends State<ParticipantsPage> {
  String _status = 'accept'; // default show accepted
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = DatabaseService().getEventParticipantsFiber(widget.eventId, status: _status);
  }

  Future<void> _reload() async {
    setState(() {
      _future = DatabaseService().getEventParticipantsFiber(widget.eventId, status: _status);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Participants'),
        actions: [
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _status,
              items: const [
                DropdownMenuItem(value: 'accept', child: Text('Accepted')),
                DropdownMenuItem(value: 'stall', child: Text('Pending')),
                DropdownMenuItem(value: 'reject', child: Text('Rejected')),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() { _status = v; });
                _reload();
              },
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Failed to load: ${snap.error}'));
          }
          final items = snap.data ?? const [];
          if (items.isEmpty) {
            return const Center(child: Text('No participants'));
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final m = items[i];
              final name = ((m['first_name'] ?? m['firstname'] ?? '') as String).toString();
              final last = ((m['last_name'] ?? m['lastname'] ?? '') as String).toString();
              final full = [name, last].where((s) => s.toString().trim().isNotEmpty).join(' ').trim();
              final status = (m['status'] ?? '').toString();
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: Text(full.isEmpty ? (m['user_id'] ?? '') : full),
                subtitle: Text(status),
              );
            },
          );
        },
      ),
    );
  }
}

