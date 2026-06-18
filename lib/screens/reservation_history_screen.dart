import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../models/reservation_model.dart';
import '../utils/user_collection_helper.dart';

class ReservationHistoryScreen extends StatefulWidget {
  const ReservationHistoryScreen({super.key});

  @override
  State<ReservationHistoryScreen> createState() => _ReservationHistoryScreenState();
}

class _ReservationHistoryScreenState extends State<ReservationHistoryScreen> {
  String? _userCollection;
  bool _isLoadingUserType = true;

  @override
  void initState() {
    super.initState();
    _loadUserCollection();
  }

  Future<void> _loadUserCollection() async {
    final collection = await UserCollectionHelper.getCurrentUserCollection();
    setState(() {
      _userCollection = collection;
      _isLoadingUserType = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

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
          'Reservation History',
          style: TextStyle(color: Color(0xFF333333)),
        ),
      ),
      body: user == null
          ? const Center(
              child: Text('Please log in to view reservation history'),
            )
          : _isLoadingUserType
              ? const Center(child: CircularProgressIndicator())
              : StreamBuilder<QuerySnapshot>(
                  stream: _userCollection == 'organizations'
                      ? FirebaseFirestore.instance
                          .collection('reservations')
                          .where('org_id', isEqualTo: user.uid)
                          .orderBy('created_at', descending: true)
                          .snapshots()
                      : FirebaseFirestore.instance
                          .collection('reservations')
                          .where('user_id', isEqualTo: user.uid)
                          .orderBy('created_at', descending: true)
                          .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No Reservations Found',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _userCollection == 'organizations'
                              ? 'Reservation history for your organization will appear here'
                              : 'Your reservation history will appear here',
                          style: TextStyle(
                            color: Colors.grey[500],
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

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header with Organization Name and Status
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _userCollection == 'organizations'
                                            ? '${reservation.areaName} - ${reservation.slotName}'
                                            : reservation.orgName,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF333333),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _userCollection == 'organizations'
                                            ? reservation.orgName
                                            : '${reservation.areaName} - ${reservation.slotName}',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFF666666),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(reservation.status)
                                        .withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    reservation.status.toUpperCase(),
                                    style: TextStyle(
                                      color: _getStatusColor(reservation.status),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            // User Information
                            _buildDetailRow(
                              Icons.person,
                              'Name',
                              reservation.userName,
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              Icons.phone,
                              'Contact Number',
                              reservation.userMobile,
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              Icons.directions_car,
                              'Vehicle Number',
                              reservation.vehicleNumber,
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              Icons.business,
                              'Organization',
                              reservation.orgName,
                            ),
                            const Divider(height: 24),
                            // Booking Details
                            _buildDetailRow(
                              Icons.access_time,
                              'Start Time',
                              DateFormat('MMM dd, yyyy HH:mm').format(
                                reservation.startTime,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              Icons.access_time,
                              'End Time',
                              DateFormat('MMM dd, yyyy HH:mm').format(
                                reservation.endTime,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              Icons.calendar_today,
                              'Booked On',
                              DateFormat('MMM dd, yyyy HH:mm').format(
                                reservation.createdAt,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              Icons.payment,
                              'Amount',
                              'Rs. ${reservation.amount.toStringAsFixed(2)}',
                            ),
                            const SizedBox(height: 8),
                            _buildDetailRow(
                              Icons.credit_card,
                              'Payment Method',
                              reservation.paymentMethod.toUpperCase(),
                            ),
                            if (reservation.cancelledAt != null) ...[
                              const SizedBox(height: 8),
                              _buildDetailRow(
                                Icons.cancel,
                                'Cancelled On',
                                DateFormat('MMM dd, yyyy HH:mm').format(
                                  reservation.cancelledAt!,
                                ),
                              ),
                              if (reservation.cancelledBy != null)
                                _buildDetailRow(
                                  Icons.info,
                                  'Cancelled By',
                                  reservation.cancelledBy == 'user'
                                      ? 'User'
                                      : reservation.cancelledBy == 'org'
                                          ? 'Organization'
                                          : 'System',
                                ),
                            ],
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

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF999999)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF999999),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF333333),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      case 'expired':
        return Colors.grey;
      case 'completed':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}
