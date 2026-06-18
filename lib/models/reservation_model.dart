import 'package:cloud_firestore/cloud_firestore.dart';

class Reservation {
  final String id;
  final String orgId;
  final String orgName; // Added for easy access
  final String areaId;
  final String areaName; // Added for easy access
  final String slotId;
  final String slotName; // Added for easy access
  final String userId;
  final String userName;
  final String userMobile;
  final String vehicleNumber;
  final double amount;
  final String paymentMethod;
  final String paymentStatus; // 'pending', 'completed', 'failed'
  final String status; // 'active', 'cancelled', 'expired', 'completed'
  final DateTime startTime;
  final DateTime endTime;
  final DateTime createdAt;
  final DateTime? cancelledAt;
  final String? cancelledBy; // 'user' or 'org' or 'system'

  Reservation({
    required this.id,
    required this.orgId,
    required this.orgName,
    required this.areaId,
    required this.areaName,
    required this.slotId,
    required this.slotName,
    required this.userId,
    required this.userName,
    required this.userMobile,
    required this.vehicleNumber,
    required this.amount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.status,
    required this.startTime,
    required this.endTime,
    required this.createdAt,
    this.cancelledAt,
    this.cancelledBy,
  });

  factory Reservation.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Reservation(
      id: doc.id,
      orgId: data['org_id'] ?? '',
      orgName: data['org_name'] ?? 'Unknown Organization',
      areaId: data['area_id'] ?? '',
      areaName: data['area_name'] ?? 'Unknown Area',
      slotId: data['slot_id'] ?? '',
      slotName: data['slot_name'] ?? 'Unknown Slot',
      userId: data['user_id'] ?? '',
      userName: data['user_name'] ?? '',
      userMobile: data['user_mobile'] ?? '',
      vehicleNumber: data['vehicle_number'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      paymentMethod: data['payment_method'] ?? '',
      paymentStatus: data['payment_status'] ?? 'pending',
      status: data['status'] ?? 'active',
      startTime: (data['start_time'] as Timestamp).toDate(),
      endTime: (data['end_time'] as Timestamp).toDate(),
      createdAt: (data['created_at'] as Timestamp).toDate(),
      cancelledAt: data['cancelled_at'] != null 
          ? (data['cancelled_at'] as Timestamp).toDate() 
          : null,
      cancelledBy: data['cancelled_by'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'org_id': orgId,
      'org_name': orgName,
      'area_id': areaId,
      'area_name': areaName,
      'slot_id': slotId,
      'slot_name': slotName,
      'user_id': userId,
      'user_name': userName,
      'user_mobile': userMobile,
      'vehicle_number': vehicleNumber,
      'amount': amount,
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,
      'status': status,
      'start_time': Timestamp.fromDate(startTime),
      'end_time': Timestamp.fromDate(endTime),
      'created_at': Timestamp.fromDate(createdAt),
      'cancelled_at': cancelledAt != null 
          ? Timestamp.fromDate(cancelledAt!) 
          : null,
      'cancelled_by': cancelledBy,
    };
  }
}







