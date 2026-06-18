
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FullParkingSchemaScreen extends StatefulWidget {
  const FullParkingSchemaScreen({super.key});

  @override
  State<FullParkingSchemaScreen> createState() => _FullParkingSchemaScreenState();
}

class _FullParkingSchemaScreenState extends State<FullParkingSchemaScreen> {
  // Hardcoded orgId as specified
  static const String _orgId = 'yj4gE6EGSee65rgA4TA8MDjLMfv1';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Full Parking Schema'),
        backgroundColor: const Color(0xFFFFA500),
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('organizations')
            .doc(_orgId)
            .collection('parking_area')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No parking areas found'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final areaDoc = snapshot.data!.docs[index];
              final areaData = areaDoc.data() as Map<String, dynamic>;
              final areaName = areaData['area_name'] ?? areaDoc.id;
              final totalSlots = (areaData['total_slots'] ?? 0) as int;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ExpansionTile(
                  title: Text(
                    areaName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text('Total Slots: $totalSlots'),
                  children: [
                    StreamBuilder<QuerySnapshot>(
                      stream: areaDoc.reference
                          .collection('slots')
                          .snapshots(),
                      builder: (context, slotsSnapshot) {
                        if (slotsSnapshot.connectionState == ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(),
                          );
                        }

                        if (!slotsSnapshot.hasData || slotsSnapshot.data!.docs.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Text('No slots found'),
                          );
                        }

                        final slots = slotsSnapshot.data!.docs;
                        int available = 0;
                        int occupied = 0;
                        int reserved = 0;

                        for (var slot in slots) {
                          final slotData = slot.data() as Map<String, dynamic>?;
                          final status = slotData?['status'] ?? 'free';
                          if (status == 'free') available++;
                          else if (status == 'occupied') occupied++;
                          else if (status == 'reserved') reserved++;
                        }

                        return Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _buildStatusChip('Available', available, Colors.green),
                                  _buildStatusChip('Occupied', occupied, Colors.red),
                                  _buildStatusChip('Reserved', reserved, Colors.orange),
                                ],
                              ),
                              const SizedBox(height: 16),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: slots.map((slot) {
                                    final slotData = slot.data() as Map<String, dynamic>?;
                                    // Use slot_number if available, otherwise extract from document ID
                                    final slotNumber = slotData?['slot_number'];
                                    String slotName;
                                    if (slotNumber != null) {
                                      slotName = 'Slot $slotNumber';
                                    } else {
                                      // Extract number from document ID (e.g., "slot_1" -> "1")
                                      final docId = slot.id;
                                      final match = RegExp(r'(\d+)$').firstMatch(docId);
                                      slotName = match != null ? 'Slot ${match.group(1)}' : docId;
                                    }
                                    
                                    // Read status from Firestore (YOLO updates: "free" or "occupied")
                                    final status = slotData?['status']?.toString().toLowerCase() ?? 'free';
                                    
                                    Color color;
                                    if (status == 'free') {
                                      color = Colors.green;
                                    } else if (status == 'occupied') {
                                      color = Colors.red;
                                    } else {
                                      // Reserved or unknown status
                                      color = Colors.orange;
                                    }

                                    return Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: Container(
                                        width: 60,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: color.withOpacity(0.2),
                                          border: Border.all(color: color, width: 1),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Center(
                                          child: Text(
                                            slotName,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: color,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatusChip(String label, int count, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            count.toString(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }
}

