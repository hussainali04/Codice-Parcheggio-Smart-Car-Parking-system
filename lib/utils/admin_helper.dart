import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminHelper {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static Future<bool> isSuperAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final doc = await _firestore.collection('super_admin').doc(user.uid).get();
    return doc.exists;
  }

  static Future<bool> isEmailBlocked(String email) async {
    final doc = await _firestore.collection('blocked_emails').doc(email.toLowerCase().trim()).get();
    return doc.exists;
  }

  static Future<void> blockEmail(String email) async {
    await _firestore.collection('blocked_emails').doc(email.toLowerCase().trim()).set({
      'email': email.toLowerCase().trim(),
      'blocked_at': FieldValue.serverTimestamp(),
      'blocked_by': _auth.currentUser?.uid,
    });
  }

  static Future<void> unblockEmail(String email) async {
    await _firestore.collection('blocked_emails').doc(email.toLowerCase().trim()).delete();
  }

  static Stream<QuerySnapshot> getAllOrganizations() {
    return _firestore.collection('organizations').snapshots();
  }

  static Stream<QuerySnapshot> getAllDrivers() {
    return _firestore.collection('drivers').snapshots();
  }

  static Stream<QuerySnapshot> getBlockedEmails() {
    return _firestore.collection('blocked_emails').snapshots();
  }

  static Future<Map<String, dynamic>> getSystemStats() async {
    try {
      final orgsSnapshot = await _firestore.collection('organizations').get();
      final driversSnapshot = await _firestore.collection('drivers').get();
      final blockedSnapshot = await _firestore.collection('blocked_emails').get();
      
      int activeOrgs = 0;
      int blockedOrgs = 0;
      for (var doc in orgsSnapshot.docs) {
        final data = doc.data();
        if (data['is_blocked'] == true) {
          blockedOrgs++;
        } else if (data['is_active'] == true) {
          activeOrgs++;
        }
      }

      int activeDrivers = 0;
      int blockedDrivers = 0;
      for (var doc in driversSnapshot.docs) {
        final data = doc.data();
        if (data['is_blocked'] == true) {
          blockedDrivers++;
        } else if (data['is_active'] == true) {
          activeDrivers++;
        }
      }

      // Get total reservations count
      final reservationsSnapshot = await _firestore
          .collection('system_stats')
          .doc('reservations')
          .get();

      final totalReservations = reservationsSnapshot.exists
          ? (reservationsSnapshot.data()?['total_reservations'] ?? 0) as int
          : 0;

      return {
        'total_organizations': orgsSnapshot.docs.length,
        'active_organizations': activeOrgs,
        'blocked_organizations': blockedOrgs,
        'total_drivers': driversSnapshot.docs.length,
        'active_drivers': activeDrivers,
        'blocked_drivers': blockedDrivers,
        'blocked_emails': blockedSnapshot.docs.length,
        'total_reservations': totalReservations,
      };
    } catch (e) {
      print('❌ Error getting system stats: $e');
      rethrow;
    }
  }

  static Future<void> deleteDriver(String driverId) async {
    try {
      // Delete from Firestore
      await _firestore.collection('drivers').doc(driverId).delete();
      
      // Note: Firebase Auth user deletion requires admin SDK or user to be signed in
      // For now, we'll just delete from Firestore
      // The user will remain in Auth but won't be able to access the app
      print('⚠️ Driver deleted from Firestore. Auth user deletion requires admin SDK.');
    } catch (e) {
      print('❌ Error deleting driver: $e');
      rethrow;
    }
  }

  static Future<void> deleteOrganization(String orgId) async {
    try {
      // Delete from Firestore
      await _firestore.collection('organizations').doc(orgId).delete();
      
      // Note: Firebase Auth user deletion requires admin SDK or user to be signed in
      // For now, we'll just delete from Firestore
      // The user will remain in Auth but won't be able to access the app
      print('⚠️ Organization deleted from Firestore. Auth user deletion requires admin SDK.');
    } catch (e) {
      print('❌ Error deleting organization: $e');
      rethrow;
    }
  }

  static Future<void> blockDriver(String driverId) async {
    // Get driver's email first
    final driverDoc = await _firestore.collection('drivers').doc(driverId).get();
    final driverData = driverDoc.data();
    final email = driverData?['email'] as String?;
    
    // Update driver status
    await _firestore.collection('drivers').doc(driverId).update({
      'is_blocked': true,
      'is_active': false, // Also set is_active to false
      'blocked_at': FieldValue.serverTimestamp(),
    });
    
    // Add email to blocked_emails collection if email exists
    if (email != null && email.isNotEmpty) {
      await blockEmail(email);
    }
  }

  static Future<void> unblockDriver(String driverId) async {
    // Get driver's email first
    final driverDoc = await _firestore.collection('drivers').doc(driverId).get();
    final driverData = driverDoc.data();
    final email = driverData?['email'] as String?;
    
    // Update driver status
    await _firestore.collection('drivers').doc(driverId).update({
      'is_blocked': false,
      'is_active': true, // Set is_active to true when unblocking
      'blocked_at': FieldValue.serverTimestamp(),
    });
    
    // Remove email from blocked_emails collection if email exists
    if (email != null && email.isNotEmpty) {
      await unblockEmail(email);
    }
  }

  static Future<void> blockOrganization(String orgId) async {
    // Get organization's email first
    final orgDoc = await _firestore.collection('organizations').doc(orgId).get();
    final orgData = orgDoc.data();
    final email = orgData?['email'] as String?;
    
    // Update organization status
    await _firestore.collection('organizations').doc(orgId).update({
      'is_blocked': true,
      'is_active': false, // Also set is_active to false
      'blocked_at': FieldValue.serverTimestamp(),
    });
    
    // Add email to blocked_emails collection if email exists
    if (email != null && email.isNotEmpty) {
      await blockEmail(email);
    }
  }

  static Future<void> unblockOrganization(String orgId) async {
    // Get organization's email first
    final orgDoc = await _firestore.collection('organizations').doc(orgId).get();
    final orgData = orgDoc.data();
    final email = orgData?['email'] as String?;
    
    // Update organization status
    await _firestore.collection('organizations').doc(orgId).update({
      'is_blocked': false,
      'is_active': true, // Set is_active to true when unblocking
      'blocked_at': FieldValue.serverTimestamp(),
    });
    
    // Remove email from blocked_emails collection if email exists
    if (email != null && email.isNotEmpty) {
      await unblockEmail(email);
    }
  }
}

