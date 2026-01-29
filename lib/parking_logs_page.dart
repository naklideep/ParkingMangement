import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class ParkingLogsPage extends StatelessWidget {
  const ParkingLogsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final logsRef = FirebaseFirestore.instance
        .collection('parking_logs')
        .orderBy('timestamp', descending: true);

    return Scaffold(
      appBar: AppBar(
        title: const Text("📜 Parking Logs"),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: logsRef.snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                "No logs yet 🚫",
                style: TextStyle(fontSize: 18),
              ),
            );
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;

              final String event = data['event'] ?? 'UNKNOWN';
              final int? slot = data['slot'];
              final Timestamp? ts = data['timestamp'];

              final time = ts != null
                  ? DateFormat('dd MMM, hh:mm:ss a').format(ts.toDate())
                  : '---';

              return Card(
                margin: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: Icon(
                    _iconForEvent(event),
                    color: _colorForEvent(event),
                  ),
                  title: Text(
                    event.replaceAll('_', ' '),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(time),
                  trailing: slot != null
                      ? Chip(
                    label: Text("Slot $slot"),
                    backgroundColor: Colors.grey.shade800,
                  )
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// 🔔 ICON BASED ON EVENT
  IconData _iconForEvent(String event) {
    switch (event) {
      case 'SLOT_OCCUPIED':
        return Icons.car_rental;
      case 'SLOT_FREED':
        return Icons.check_circle;
      case 'ENTRY_GATE_OPEN':
        return Icons.login;
      case 'EXIT_GATE_OPEN':
        return Icons.logout;
      case 'PARKING_FULL':
        return Icons.warning;
      default:
        return Icons.info;
    }
  }

  /// 🎨 COLOR BASED ON EVENT
  Color _colorForEvent(String event) {
    switch (event) {
      case 'SLOT_OCCUPIED':
        return Colors.red;
      case 'SLOT_FREED':
        return Colors.green;
      case 'ENTRY_GATE_OPEN':
        return Colors.blue;
      case 'EXIT_GATE_OPEN':
        return Colors.orange;
      case 'PARKING_FULL':
        return Colors.deepOrange;
      default:
        return Colors.grey;
    }
  }
}
