import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/reservation_model.dart';
import '../services/payment_service.dart';

class SlotBookingScreen extends StatefulWidget {
  final String orgId;
  final String orgName;
  final String areaId;
  final String areaName;
  final String slotId;
  final String slotName;

  const SlotBookingScreen({
    super.key,
    required this.orgId,
    required this.orgName,
    required this.areaId,
    required this.areaName,
    required this.slotId,
    required this.slotName,
  });

  @override
  State<SlotBookingScreen> createState() => _SlotBookingScreenState();
}

class _SlotBookingScreenState extends State<SlotBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _vehicleNumberController = TextEditingController();
  String _selectedPaymentMethod = 'card';
  bool _isLoading = false;
  double _bookingAmount = 100.0; // Default amount, can be fetched from org settings

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _vehicleNumberController.dispose();
    super.dispose();
  }

  Future<void> _bookSlot() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not logged in');
      }

      // Get user email from Firestore
      final driverDoc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .get();
      final driverData = driverDoc.data();
      final userEmail = driverData is Map<String, dynamic>
          ? (driverData['email'] ?? user.email ?? '')
          : (user.email ?? '');

      final userName = _nameController.text.trim();
      final userMobile = _mobileController.text.trim();
      final vehicleNumber = _vehicleNumberController.text.trim();

      // Process payment (simulated for now)
      final paymentResult = await PaymentService.processPayment(
        amount: _bookingAmount,
        method: _selectedPaymentMethod,
        orgId: widget.orgId,
        userId: user.uid,
        userName: userName,
        userEmail: userEmail,
        userMobile: userMobile,
      );

      if (!paymentResult['success']) {
        throw Exception(paymentResult['message'] ?? 'Payment failed');
      }

      // Create reservation
      final now = DateTime.now();
      final endTime = now.add(const Duration(minutes: 30)); // 30 minutes reservation

      final reservation = Reservation(
        id: '', // Will be set by Firestore
        orgId: widget.orgId,
        orgName: widget.orgName,
        areaId: widget.areaId,
        areaName: widget.areaName,
        slotId: widget.slotId,
        slotName: widget.slotName,
        userId: user.uid,
        userName: userName,
        userMobile: userMobile,
        vehicleNumber: vehicleNumber,
        amount: _bookingAmount,
        paymentMethod: _selectedPaymentMethod,
        paymentStatus: paymentResult['status'] ?? 'completed',
        status: 'active',
        startTime: now,
        endTime: endTime,
        createdAt: now,
      );

      // Save to Firestore
      final batch = FirebaseFirestore.instance.batch();

      // Add reservation
      final reservationRef = FirebaseFirestore.instance
          .collection('reservations')
          .doc();
      batch.set(reservationRef, reservation.toMap());

      // Update slot status
      final slotRef = FirebaseFirestore.instance
          .collection('organizations')
          .doc(widget.orgId)
          .collection('parking_area')
          .doc(widget.areaId)
          .collection('slots')
          .doc(widget.slotId);
      batch.update(slotRef, {
        'status': 'reserved',
        'reserved_by': user.uid,
        'reserved_at': FieldValue.serverTimestamp(),
      });

      // Update area stats
      final areaRef = FirebaseFirestore.instance
          .collection('organizations')
          .doc(widget.orgId)
          .collection('parking_area')
          .doc(widget.areaId);
      // Increment reserved_slots (will create field if it doesn't exist)
      // Decrement free_slots when slot is reserved
      batch.update(areaRef, {
        'reserved_slots': FieldValue.increment(1),
        'free_slots': FieldValue.increment(-1),
      });

      // Update super admin stats
      final adminStatsRef = FirebaseFirestore.instance
          .collection('system_stats')
          .doc('reservations');
      batch.set(adminStatsRef, {
        'total_reservations': FieldValue.increment(1),
      }, SetOptions(merge: true));

      await batch.commit();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'Slot Reserved Successfully!',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Payment: Rs. ${_bookingAmount.toStringAsFixed(2)} (Booking + Parking)',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'Transaction ID: ${paymentResult['transaction_id']}',
                  style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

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
          'Book ${widget.slotName}',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Booking Info Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Booking Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow('Organization', widget.orgName),
                      _buildInfoRow('Area', widget.areaName),
                      _buildInfoRow('Slot', widget.slotName),
                      const Divider(height: 24),
                      // Payment Breakdown
                      const Text(
                        'Payment Breakdown',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF666666),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow('Booking Fee', 'Rs. ${(_bookingAmount * 0.5).toStringAsFixed(2)}'), // 50% booking fee
                      _buildInfoRow('Parking Fee', 'Rs. ${(_bookingAmount * 0.5).toStringAsFixed(2)}'), // 50% parking fee
                      const Divider(height: 16),
                      // Total
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF333333),
                            ),
                          ),
                          Text(
                            'Rs. ${_bookingAmount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFFFA500),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline, size: 16, color: Colors.orange),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Includes: Booking + Parking (30 minutes)',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange[800],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow('Duration', '30 minutes'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Form Fields
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _mobileController,
                decoration: const InputDecoration(
                  labelText: 'Mobile Number',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                  hintText: '03XXXXXXXXX',
                ),
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly, // Only allow digits
                  LengthLimitingTextInputFormatter(11), // Max 11 digits
                ],
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter mobile number';
                  }
                  
                  final phone = value.trim();
                  
                  // Check if exactly 11 digits
                  if (phone.length != 11) {
                    return 'Mobile number must be exactly 11 digits';
                  }
                  
                  // Check if starts with "03"
                  if (!phone.startsWith('03')) {
                    return 'Mobile number must start with 03';
                  }
                  
                  // Additional check: all remaining digits should be numbers (already ensured by inputFormatter)
                  final remainingDigits = phone.substring(2);
                  if (remainingDigits.length != 9 || !RegExp(r'^[0-9]{9}$').hasMatch(remainingDigits)) {
                    return 'Please enter a valid mobile number';
                  }
                  
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _vehicleNumberController,
                decoration: const InputDecoration(
                  labelText: 'Vehicle Number',
                  prefixIcon: Icon(Icons.directions_car),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter vehicle number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              // Payment Method
              const Text(
                'Payment Method',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              RadioListTile<String>(
                title: const Text('Credit/Debit Card (Simulated)'),
                subtitle: const Text('Payment simulation for testing'),
                value: 'card',
                groupValue: _selectedPaymentMethod,
                onChanged: (value) {
                  setState(() => _selectedPaymentMethod = value!);
                },
              ),
              RadioListTile<String>(
                title: const Text('JazzCash (Simulated)'),
                subtitle: const Text('Payment simulation for testing'),
                value: 'jazzcash',
                groupValue: _selectedPaymentMethod,
                onChanged: (value) {
                  setState(() => _selectedPaymentMethod = value!);
                },
              ),
              const SizedBox(height: 24),
              // Book Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _bookSlot,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFA500),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Pay & Book Slot',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Rs. ${_bookingAmount.toStringAsFixed(2)} (Booking + Parking)',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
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

