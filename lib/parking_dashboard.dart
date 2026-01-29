import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class ParkingDashboard extends StatelessWidget {
  const ParkingDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final dbRef = FirebaseDatabase.instance.ref("parking");

    return Scaffold(
      appBar: AppBar(title: const Text("Smart Parking")),
      body: StreamBuilder<DatabaseEvent>(
        stream: dbRef.onValue,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.snapshot.value as Map;

          int freeSlots = data['freeSlots'] ?? 0;
          int activeSlot = data['activeSlot'] ?? 0;
          bool carAtEntry = data['carAtEntry'] ?? false;
          bool night = data['night'] ?? false;
          Map slots = data['slots'] ?? {};

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Free Slots: $freeSlots",
                    style: const TextStyle(fontSize: 22)),

                const SizedBox(height: 10),

                Text(
                  carAtEntry
                      ? "Guide to Slot $activeSlot"
                      : "No car at entry",
                  style: const TextStyle(fontSize: 18),
                ),

                const SizedBox(height: 10),

                Text("Night Mode: ${night ? "ON" : "OFF"}"),

                const SizedBox(height: 20),

                const Text("Slots", style: TextStyle(fontSize: 20)),

                for (int i = 1; i <= 4; i++)
                  ListTile(
                    leading: Icon(
                      Icons.local_parking,
                      color: slots['slot$i'] == true
                          ? Colors.red
                          : Colors.green,
                    ),
                    title: Text("Slot $i"),
                    subtitle: Text(
                      slots['slot$i'] == true
                          ? "Occupied"
                          : "Available",
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
