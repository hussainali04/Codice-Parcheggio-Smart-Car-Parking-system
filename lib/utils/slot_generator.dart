import 'package:cloud_firestore/cloud_firestore.dart';

class SlotGenerator {
  static List<String> generateSlotIds({
    required String pattern,
    required int capacity,
  }) {
    List<String> slots = [];
    if (pattern.contains('{01}')) {
      for (int i = 1; i <= capacity; i++) {
        slots.add(pattern.replaceAll('{01}', i.toString().padLeft(2, '0')));
      }
    } else if (pattern.contains('{001}')) {
      for (int i = 1; i <= capacity; i++) {
        slots.add(pattern.replaceAll('{001}', i.toString().padLeft(3, '0')));
      }
    } else if (pattern.contains('{num}')) {
      for (int i = 1; i <= capacity; i++) {
        slots.add(pattern.replaceAll('{num}', i.toString()));
      }
    } else {
      for (int i = 1; i <= capacity; i++) {
        slots.add('${pattern}-${i.toString().padLeft(2, '0')}');
      }
    }
    return slots;
  }

  static Future<void> createSlotsBatch({
    required DocumentReference areaRef,
    required List<String> slotIds,
    required String vehicleType,
  }) async {
    const batchSize = 500;
    for (int i = 0; i < slotIds.length; i += batchSize) {
      final batch = FirebaseFirestore.instance.batch();
      final end = (i + batchSize < slotIds.length) ? i + batchSize : slotIds.length;
      for (int j = i; j < end; j++) {
        final slotRef = areaRef.collection('slots').doc(slotIds[j]);
        batch.set(slotRef, {
          'slot_name': slotIds[j],
          'status': 'available',
          'reserved_by': null,
          'vehicle_type': vehicleType,
          'created_at': FieldValue.serverTimestamp(),
          'updated_at': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
    print('✅ Created ${slotIds.length} slots');
  }
}




