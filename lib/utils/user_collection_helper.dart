import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserCollectionHelper {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Detects which Firestore collection the current user belongs to
  /// Returns: 'super_admin', 'organizations', or 'drivers'
  static Future<String> detectUserCollection(String uid) async {
    try {
      // Check super_admin first
      final superAdminDoc = await _firestore
          .collection('super_admin')
          .doc(uid)
          .get();
      if (superAdminDoc.exists) return 'super_admin';

      // Check organizations
      final orgDoc = await _firestore
          .collection('organizations')
          .doc(uid)
          .get();
      if (orgDoc.exists) return 'organizations';

      // Check drivers
      final driverDoc = await _firestore
          .collection('drivers')
          .doc(uid)
          .get();
      if (driverDoc.exists) return 'drivers';
    } catch (e) {
      print('Error detecting user collection: $e');
    }
    return 'drivers'; // Default fallback
  }

  /// Gets the current user's collection
  static Future<String> getCurrentUserCollection() async {
    final user = _auth.currentUser;
    if (user == null) return 'drivers';
    return await detectUserCollection(user.uid);
  }
}




