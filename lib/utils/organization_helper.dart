import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'slot_generator.dart';

class OrganizationHelper {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static Future<void> addOrganizationWithParking({
    required String orgName,
    required String ownerName,
    required String email,
    required String phone,
    required String address,
    required String password,
    required double latitude,
    required double longitude,
    required List<ParkingAreaInput> parkingAreas,
    String? superAdminEmail,
    String? superAdminPassword,
  }) async {
    // Save super admin's credentials before creating organization
    // (createUserWithEmailAndPassword will sign in the new user, signing out super admin)
    final currentUser = _auth.currentUser;
    final savedSuperAdminEmail = superAdminEmail ?? currentUser?.email;
    
    try {
      // Step 1: Create Firebase Auth account with email/password
      // Firebase Auth automatically generates a unique UID for the user
      // This UID will be used as the document ID in Firestore
      // NOTE: This will sign in the new organization user, signing out the super admin
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.toLowerCase().trim(),
        password: password,
      );
      
      // Step 2: Get the automatically generated UID from Firebase Auth
      // This UID is unique, secure, and links the Auth account to Firestore document
      final uid = userCredential.user!.uid;

      // Calculate total slots
      int totalSlots = 0;
      for (var area in parkingAreas) {
        totalSlots += area.capacity;
      }

      // Step 3: Create organization document in Firestore using the UID as document ID
      // The UID connects the Firebase Auth account to the Firestore document
      // When the organization logs in, we can find their data using this same UID
      await _firestore.collection('organizations').doc(uid).set({
        'org_name': orgName,
        'owner_name': ownerName,
        'email': email.toLowerCase().trim(),
        'phone': phone,
        'parking_location_text': address,
        'latitude': latitude,
        'longitude': longitude,
        'total_areas': parkingAreas.length,
        'total_slots': totalSlots,
        'role': 'admin',
        'is_active': true,
        'is_blocked': false,
        'created_at': FieldValue.serverTimestamp(),
      });

      // Create parking areas and slots
      for (var areaInput in parkingAreas) {
        final areaId = _generateAreaId(areaInput.areaName);
        final areaRef = _firestore
            .collection('organizations')
            .doc(uid)
            .collection('parking_areas')
            .doc(areaId);

        await areaRef.set({
          'area_name': areaInput.areaName,
          'capacity': areaInput.capacity,
          'available_slots': areaInput.capacity,
          'latitude': areaInput.latitude ?? latitude,
          'longitude': areaInput.longitude ?? longitude,
          'created_at': FieldValue.serverTimestamp(),
        });

        // Auto-generate slots if enabled
        if (areaInput.autoGenerate) {
          final slotIds = SlotGenerator.generateSlotIds(
            pattern: areaInput.pattern,
            capacity: areaInput.capacity,
          );
          await SlotGenerator.createSlotsBatch(
            areaRef: areaRef,
            slotIds: slotIds,
            vehicleType: areaInput.vehicleType ?? 'car',
          );
        }
      }
      
      // Step 4: Sign super admin back in (if credentials provided)
      // This is necessary because createUserWithEmailAndPassword signs in the new user
      if (savedSuperAdminEmail != null && superAdminPassword != null) {
        try {
          await _auth.signOut(); // Sign out the new organization user
          await _auth.signInWithEmailAndPassword(
            email: savedSuperAdminEmail,
            password: superAdminPassword,
          );
          print('✅ Super admin signed back in');
        } catch (e) {
          print('⚠️ Warning: Could not sign super admin back in: $e');
          // Don't throw - organization was created successfully
        }
      }
      
      print('✅ Organization created: $orgName with ${parkingAreas.length} areas');
    } catch (e) {
      print('❌ Error creating organization: $e');
      
      // Try to sign super admin back in even if there was an error
      if (savedSuperAdminEmail != null && superAdminPassword != null) {
        try {
          await _auth.signOut();
          await _auth.signInWithEmailAndPassword(
            email: savedSuperAdminEmail,
            password: superAdminPassword,
          );
        } catch (_) {
          // Ignore errors during recovery
        }
      }
      
      rethrow;
    }
  }

  static String _generateAreaId(String name) {
    return name.toLowerCase()
        .replaceAll(' ', '_')
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');
  }

  static Future<Map<String, dynamic>> getParkingStats(String orgId) async {
    try {
      final areasSnapshot = await _firestore
          .collection('organizations')
          .doc(orgId)
          .collection('parking_areas')
          .get();

      int totalSlots = 0;
      int availableSlots = 0;
      int filledSlots = 0;
      int reservedSlots = 0;

      for (var areaDoc in areasSnapshot.docs) {
        final areaData = areaDoc.data();
        final capacity = (areaData['capacity'] ?? 0) as int;
        totalSlots += capacity;

        final slotsSnapshot = await areaDoc.reference
            .collection('slots')
            .get();

        for (var slotDoc in slotsSnapshot.docs) {
          final slotData = slotDoc.data();
          final status = slotData['status'] ?? 'available';

          if (status == 'available') {
            availableSlots++;
          } else if (status == 'occupied') {
            filledSlots++;
          } else if (status == 'reserved') {
            reservedSlots++;
          }
        }
      }

      return {
        'total_slots': totalSlots,
        'available_slots': availableSlots,
        'filled_slots': filledSlots,
        'reserved_slots': reservedSlots,
        'total_areas': areasSnapshot.docs.length,
      };
    } catch (e) {
      print('❌ Error getting parking stats: $e');
      rethrow;
    }
  }
}

class ParkingAreaInput {
  final String areaName;
  final int capacity;
  final String pattern;
  final bool autoGenerate;
  final String? vehicleType;
  final double? latitude;
  final double? longitude;

  ParkingAreaInput({
    required this.areaName,
    required this.capacity,
    this.pattern = 'A-{01}',
    this.autoGenerate = true,
    this.vehicleType,
    this.latitude,
    this.longitude,
  });
}

