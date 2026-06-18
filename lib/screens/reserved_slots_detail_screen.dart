import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/reservation_model.dart';

class ReservedSlotsDetailScreen extends StatelessWidget {
  final String orgId;
  final String areaId;

  const ReservedSlotsDetailScreen({
    super.key,
    required this.orgId,
    required this.areaId,
  });

  Future<void> _cancelReservation(
    BuildContext context,
    String reservationId,
    String slotId,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Reservation'),
        content: const Text(
          'Are you sure you want to cancel this reservation?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final batch = FirebaseFirestore.instance.batch();

      // Update reservation
      final reservationRef = FirebaseFirestore.instance
          .collection('reservations')
          .doc(reservationId);
      batch.update(reservationRef, {
        'status': 'cancelled',
        'cancelled_at': FieldValue.serverTimestamp(),
        'cancelled_by': 'org',
      });

      // Update slot status
      final slotRef = FirebaseFirestore.instance
          .collection('organizations')
          .doc(orgId)
          .collection('parking_area')
          .doc(areaId)
          .collection('slots')
          .doc(slotId);
      batch.update(slotRef, {
        'status': 'free',
        'reserved_by': FieldValue.delete(),
        'reserved_at': FieldValue.delete(),
      });

      // Update area stats
      final areaRef = FirebaseFirestore.instance
          .collection('organizations')
          .doc(orgId)
          .collection('parking_area')
          .doc(areaId);
      batch.update(areaRef, {
        'reserved_slots': FieldValue.increment(-1),
        'free_slots': FieldValue.increment(1),
      });

      await batch.commit();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reservation cancelled successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF333333)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Reserved Slots',
          style: TextStyle(color: Color(0xFF333333)),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('reservations')
            .where('org_id', isEqualTo: orgId)
            .where('area_id', isEqualTo: areaId)
            .where('status', isEqualTo: 'active')
            .orderBy('start_time', descending: true)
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
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.bookmark_border,
                    size: 80,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No Active Reservations',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final reservation = Reservation.fromFirestore(doc);
              final timeRemaining = reservation.endTime.difference(DateTime.now());

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            reservation.slotName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (timeRemaining.inMinutes > 0)
                            Chip(
                              label: Text('${timeRemaining.inMinutes} min left'),
                              backgroundColor: Colors.orange.withOpacity(0.2),
                            )
                          else
                            const Chip(
                              label: Text('Expired'),
                              backgroundColor: Colors.red,
                            ),
                        ],
                      ),
                      const Divider(height: 24),
                      _buildInfoRow('Name', reservation.userName),
                      _buildInfoRow('Mobile', reservation.userMobile),
                      _buildInfoRow('Vehicle', reservation.vehicleNumber),
                      _buildInfoRow(
                        'Amount',
                        'Rs. ${reservation.amount.toStringAsFixed(2)}',
                      ),
                      _buildInfoRow(
                        'Start Time',
                        DateFormat('MMM dd, yyyy HH:mm').format(
                          reservation.startTime,
                        ),
                      ),
                      _buildInfoRow(
                        'End Time',
                        DateFormat('MMM dd, yyyy HH:mm').format(
                          reservation.endTime,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => _cancelReservation(
                            context,
                            reservation.id,
                            reservation.slotId,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Cancel Reservation'),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF999999)),
          ),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF333333),
            ),
          ),
        ],
      ),
    );
  }
}







