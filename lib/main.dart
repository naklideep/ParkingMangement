import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'parking_logs_page.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const ParkingApp());
}

class ParkingApp extends StatelessWidget {
  const ParkingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Parking',
      theme: ThemeData.dark(),
      home: const ParkingDashboard(),
    );
  }
}

class ParkingDashboard extends StatefulWidget {
  const ParkingDashboard({super.key});

  @override
  State<ParkingDashboard> createState() => _ParkingDashboardState();
}

class _ParkingDashboardState extends State<ParkingDashboard> {
  final DatabaseReference ref =
  FirebaseDatabase.instance.ref("parking");

  /// 🔁 PREVIOUS STATE (FOR LOGGING)
  int? prevFreeSlots;
  bool? prevEntryGate;
  bool? prevExitGate;
  int? prevActiveSlot;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("🚗 Smart Parking"),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: "View Logs",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ParkingLogsPage(),
                ),
              );
            },
          ),
        ],
      ),

      body: StreamBuilder<DatabaseEvent>(
        stream: ref.onValue,
        builder: (context, snapshot) {
          if (!snapshot.hasData ||
              snapshot.data!.snapshot.value == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final data =
          snapshot.data!.snapshot.value as Map<dynamic, dynamic>;

          final Map slots = data['slots'] ?? {};

          final int freeSlots = data['freeSlots'] ?? 0;
          final bool night = data['night'] ?? false;
          final bool entryGate = data['entryGate'] ?? false;
          final bool exitGate = data['exitGate'] ?? false;
          final int activeSlot = data['activeSlot'] ?? 0;

          /// 🔥 HANDLE LOGGING HERE
          _handleLogs(
            freeSlots: freeSlots,
            entryGate: entryGate,
            exitGate: exitGate,
            activeSlot: activeSlot,
          );

          return Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              child: Column(
                children: [

                  /// 🌗 DAY / NIGHT
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.wb_sunny),
                      title: const Text("Environment"),
                      trailing: Text(
                        night ? "NIGHT" : "DAY",
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  /// 🅿️ SLOTS
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      slotTile("Slot 1", slots['slot1'] == true, Colors.blue),
                      slotTile("Slot 2", slots['slot2'] == true, Colors.red),
                      slotTile("Slot 3", slots['slot3'] == true, Colors.green),
                      slotTile("Slot 4", slots['slot4'] == true, Colors.black-git),
                    ],
                  ),

                  const SizedBox(height: 10),

                  /// 📊 FREE SLOTS
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.local_parking),
                      title: const Text("Free Slots"),
                      trailing: Text(
                        freeSlots.toString(),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  /// 🚧 GATES STATUS
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.door_front_door),
                      title: const Text("Entry Gate"),
                      trailing: gateStatus(entryGate),
                    ),
                  ),

                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.exit_to_app),
                      title: const Text("Exit Gate"),
                      trailing: gateStatus(exitGate),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// 🧠 LOGIC: RTDB → FIRESTORE
  void _handleLogs({
    required int freeSlots,
    required bool entryGate,
    required bool exitGate,
    required int activeSlot,
  }) {
    final logs = FirebaseFirestore.instance.collection('parking_logs');

    // SLOT OCCUPIED / FREED
    if (prevFreeSlots != null) {
      if (freeSlots < prevFreeSlots!) {
        logs.add({
          'event': 'SLOT_OCCUPIED',
          'slot': activeSlot,
          'timestamp': FieldValue.serverTimestamp(),
        });
      } else if (freeSlots > prevFreeSlots!) {
        logs.add({
          'event': 'SLOT_FREED',
          'slot': activeSlot,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }
    }

    // ENTRY GATE OPEN
    if (prevEntryGate == false && entryGate == true) {
      logs.add({
        'event': 'ENTRY_GATE_OPEN',
        'timestamp': FieldValue.serverTimestamp(),
      });
    }

    // EXIT GATE OPEN
    if (prevExitGate == false && exitGate == true) {
      logs.add({
        'event': 'EXIT_GATE_OPEN',
        'timestamp': FieldValue.serverTimestamp(),
      });
    }

    // PARKING FULL
    if (freeSlots == 0 && prevFreeSlots != 0) {
      logs.add({
        'event': 'PARKING_FULL',
        'timestamp': FieldValue.serverTimestamp(),
      });
    }

    prevFreeSlots = freeSlots;
    prevEntryGate = entryGate;
    prevExitGate = exitGate;
    prevActiveSlot = activeSlot;
  }

  /// 🅿️ SLOT TILE
  Widget slotTile(String name, bool occupied, Color slotColor) {
    return Card(
      color: occupied ? slotColor.withOpacity(0.85) : Colors.grey.shade300,
      child: Center(
        child: Text(
          "$name\n${occupied ? "FULL" : "FREE"}",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: occupied ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }

  /// 🚪 GATE STATUS
  Widget gateStatus(bool open) {
    return Text(
      open ? "OPEN" : "CLOSED",
      style: TextStyle(
        fontSize: 18,
        color: open ? Colors.green : Colors.red,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
