import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'slot_booking_screen.dart';
import 'pay_parking_fees_screen.dart';

class OrganizationParkingSchemaScreen extends StatelessWidget {
  final String orgId;
  final String orgName;

  const OrganizationParkingSchemaScreen({
    super.key,
    required this.orgId,
    required this.orgName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFA500),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          orgName,
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('organizations')
            .doc(orgId)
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
            return const Center(
              child: Text('No parking areas found'),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Walk-in Customer Payment Option (Separate Card)
              Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFA500).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFFFA500).withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.payment,
                            size: 24,
                            color: Color(0xFFFFA500),
                          ),
                          const SizedBox(width: 12),
                          const Text(
                            'Walk-in Customer?',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFFFA500),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Pay parking fees only (without slot reservation)',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.orange[800],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PayParkingFeesScreen(
                                  orgId: orgId,
                                  orgName: orgName,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.payment, size: 20),
                          label: const Text(
                            'Pay Parking Fees Only',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFA500),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Parking Areas List
              ...snapshot.data!.docs.map<Widget>((areaDoc) {
                final areaData = areaDoc.data() as Map<String, dynamic>;
                final areaName = areaData['area_name'] ?? areaDoc.id;
                final totalSlots = (areaData['total_slots'] ?? 0) as int;
                final freeSlots = (areaData['free_slots'] ?? 0) as int;
                final occupiedSlots = (areaData['occupied_slots'] ?? 0) as int;
                final reservedSlots = (areaData['reserved_slots'] ?? 0) as int;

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
                  subtitle: Text('Total: $totalSlots | Available: $freeSlots | Occupied: $occupiedSlots | Reserved: $reservedSlots'),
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
                          final status = slotData?['status']?.toString().toLowerCase() ?? 'free';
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
                                    final slotNumber = slotData?['slot_number'];
                                    String slotName;
                                    if (slotNumber != null) {
                                      slotName = 'Slot $slotNumber';
                                    } else {
                                      final docId = slot.id;
                                      final match = RegExp(r'(\d+)$').firstMatch(docId);
                                      slotName = match != null ? 'Slot ${match.group(1)}' : docId;
                                    }
                                    
                                    final status = slotData?['status']?.toString().toLowerCase() ?? 'free';
                                    
                                    Color color;
                                    if (status == 'free') {
                                      color = Colors.green;
                                    } else if (status == 'occupied') {
                                      color = Colors.red;
                                    } else {
                                      color = Colors.orange;
                                    }

                                    return GestureDetector(
                                      onTap: status == 'free' ? () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => SlotBookingScreen(
                                              orgId: orgId,
                                              orgName: orgName,
                                              areaId: areaDoc.id,
                                              areaName: areaName,
                                              slotId: slot.id,
                                              slotName: slotName,
                                            ),
                                          ),
                                        );
                                      } : null,
                                      child: Padding(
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
              }).toList(),
            ],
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


