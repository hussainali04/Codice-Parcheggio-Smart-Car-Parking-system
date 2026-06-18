import 'package:cloud_firestore/cloud_firestore.dart';

class DummyDataSeeder {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> seedMallData() async {
    final orgId = 'mall'; // simple dummy id

    // 1) Create Organization (Mall)
    await _db.collection('organizations').doc(orgId).set({
      'org_name': 'Mall Parking',
      'owner_name': 'Mall Admin',
      'email': 'mall_admin@example.com',
      'parking_location_text': 'City Center',
      'latitude': 31.1234,      // demo coordinates
      'longitude': 74.5678,
      'total_areas': 2,
      'role': 'admin',
      'created_at': FieldValue.serverTimestamp(),
    });

    // 2) Parking Area: Basement A
    final basementARef = _db
        .collection('organizations')
        .doc(orgId)
        .collection('parking_areas')
        .doc('basement_a');

    await basementARef.set({
      'area_name': 'Basement A',
      'capacity': 10,
      'available_slots': 10,
      'latitude': 31.1233,
      'longitude': 74.5677,
      'created_at': FieldValue.serverTimestamp(),
    });

    // 3) Parking Area: Ground Floor
    final groundFloorRef = _db
        .collection('organizations')
        .doc(orgId)
        .collection('parking_areas')
        .doc('ground_floor');

    await groundFloorRef.set({
      'area_name': 'Ground Floor',
      'capacity': 5,
      'available_slots': 5,
      'latitude': 31.1235,
      'longitude': 74.5679,
      'created_at': FieldValue.serverTimestamp(),
    });

    // 4) Slots for Basement A (A-01 ... A-10)
    for (int i = 1; i <= 10; i++) {
      final slotId = 'A-${i.toString().padLeft(2, '0')}';
      await basementARef.collection('slots').doc(slotId).set({
        'slot_name': slotId,
        'status': 'available',
        'reserved_by': null,
        'vehicle_type': 'car',
        'updated_at': FieldValue.serverTimestamp(),
      });
    }

    // 5) Slots for Ground Floor (G-01 ... G-05)
    for (int i = 1; i <= 5; i++) {
      final slotId = 'G-${i.toString().padLeft(2, '0')}';
      await groundFloorRef.collection('slots').doc(slotId).set({
        'slot_name': slotId,
        'status': 'available',
        'reserved_by': null,
        'vehicle_type': 'car',
        'updated_at': FieldValue.serverTimestamp(),
      });
    }

    print('✅ Mall Dummy Data Added Successfully!');
  }
}
