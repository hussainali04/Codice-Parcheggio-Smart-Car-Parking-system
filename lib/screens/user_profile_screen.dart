import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'edit_name_screen.dart';
import 'edit_email_screen.dart';
import 'edit_phone_screen.dart';
import 'edit_date_of_birth_screen.dart';
import 'edit_vehicle_numbers_screen.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  String? _profileImageUrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  String? _userCollection;

  Future<void> _loadProfileData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // Detect user role
      final superAdminDoc = await FirebaseFirestore.instance
          .collection('super_admin')
          .doc(user.uid)
          .get();
      
      if (superAdminDoc.exists) {
        _userCollection = 'super_admin';
        if (mounted) {
          setState(() {
            _profileImageUrl = superAdminDoc.data()?['profile_image_url'];
          });
        }
        return;
      }

      final orgDoc = await FirebaseFirestore.instance
          .collection('organizations')
          .doc(user.uid)
          .get();
      
      if (orgDoc.exists) {
        _userCollection = 'organizations';
        if (mounted) {
          setState(() {
            _profileImageUrl = orgDoc.data()?['profile_image_url'];
          });
        }
        return;
      }

      final driverDoc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .get();
      
      if (driverDoc.exists) {
        _userCollection = 'drivers';
        if (mounted) {
          setState(() {
            _profileImageUrl = driverDoc.data()?['profile_image_url'];
          });
        }
      }
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image == null) return;

      setState(() => _isLoading = true);

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Upload to Firebase Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_pictures')
          .child('${user.uid}.jpg');

      await storageRef.putFile(File(image.path));
      final downloadUrl = await storageRef.getDownloadURL();

      // Update Firestore - use detected collection
      if (_userCollection == null) {
        // Fallback to drivers if not detected
        _userCollection = 'drivers';
      }
      await FirebaseFirestore.instance
          .collection(_userCollection!)
          .doc(user.uid)
          .update({'profile_image_url': downloadUrl});

      if (mounted) {
        setState(() {
          _profileImageUrl = downloadUrl;
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile picture updated')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<String?> _detectUserCollection(String uid) async {
    try {
      final superAdminDoc = await FirebaseFirestore.instance
          .collection('super_admin')
          .doc(uid)
          .get();
      if (superAdminDoc.exists) return 'super_admin';

      final orgDoc = await FirebaseFirestore.instance
          .collection('organizations')
          .doc(uid)
          .get();
      if (orgDoc.exists) return 'organizations';

      final driverDoc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(uid)
          .get();
      if (driverDoc.exists) return 'drivers';
    } catch (e) {
      // Handle error
    }
    return 'drivers'; // Default fallback
  }

  void _showImagePickerDialog() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in')),
      );
    }

    final Color backgroundColor = const Color(0xFFF5F5F5);
    final Color cardColor = Colors.white;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF333333)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Profile',
          style: TextStyle(color: Color(0xFF333333)),
        ),
      ),
      body: FutureBuilder<String?>(
        future: _detectUserCollection(user.uid),
        builder: (context, collectionSnapshot) {
          if (collectionSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final collection = collectionSnapshot.data ?? 'drivers';
          
          return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection(collection)
                .doc(user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || !snapshot.data!.exists) {
                return const Center(child: Text('Profile not found'));
              }

              final data = snapshot.data!.data() as Map<String, dynamic>;
              final profileImageUrl = data['profile_image_url'] ?? _profileImageUrl;
              
              // Determine fields based on user role
              final isOrganization = collection == 'organizations';
              final isSuperAdmin = collection == 'super_admin';
              
              final name = isOrganization 
                  ? (data['org_name'] ?? data['name'] ?? 'Not set')
                  : (data['name'] ?? 'Not set');
              final email = data['email'] ?? user.email ?? 'Not set';
              final phone = data['phone'] ?? 'Not set';
              final ownerName = isOrganization ? (data['owner_name'] ?? 'Not set') : null;
              final address = isOrganization ? (data['parking_location_text'] ?? data['address'] ?? 'Not set') : null;
              final dateOfBirth = !isOrganization && !isSuperAdmin ? (data['date_of_birth'] ?? 'Not set') : null;
              final vehicleNumbers = !isOrganization && !isSuperAdmin 
                  ? ((data['vehicle_numbers'] as List<dynamic>?)
                          ?.map((e) => e.toString())
                          .toList() ?? [])
                  : null;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Profile Picture Section
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundColor: Colors.grey[300],
                          backgroundImage: profileImageUrl != null
                              ? NetworkImage(profileImageUrl)
                              : null,
                          child: profileImageUrl == null
                              ? const Icon(Icons.person, size: 60, color: Colors.grey)
                              : null,
                        ),
                        if (_isLoading)
                          const Positioned.fill(
                            child: CircularProgressIndicator(),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton.icon(
                      onPressed: _isLoading ? null : _showImagePickerDialog,
                      icon: const Icon(Icons.edit, color: Color(0xFFFFA500)),
                      label: const Text(
                        'Edit',
                        style: TextStyle(color: Color(0xFFFFA500)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Profile Fields
                  _buildProfileField(
                    context,
                    icon: Icons.person_outline,
                    label: isOrganization ? 'Organization Name' : 'Name',
                    value: name,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditNameScreen(initialName: name),
                        ),
                      );
                    },
                  ),
                  if (ownerName != null)
                    _buildProfileField(
                      context,
                      icon: Icons.badge_outlined,
                      label: 'Owner Name',
                      value: ownerName,
                      onTap: () {
                        // TODO: Add edit owner name screen if needed
                      },
                    ),
                  _buildProfileField(
                    context,
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: email,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditEmailScreen(initialEmail: email),
                        ),
                      );
                    },
                  ),
                  _buildProfileField(
                    context,
                    icon: Icons.phone_outlined,
                    label: 'Phone',
                    value: phone,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditPhoneScreen(initialPhone: phone),
                        ),
                      );
                    },
                  ),
                  if (address != null)
                    _buildProfileField(
                      context,
                      icon: Icons.location_on_outlined,
                      label: 'Address',
                      value: address,
                      onTap: () {
                        // TODO: Add edit address screen if needed
                      },
                    ),
                  if (dateOfBirth != null)
                    _buildProfileField(
                      context,
                      icon: Icons.calendar_today_outlined,
                      label: 'Date of Birth',
                      value: dateOfBirth,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditDateOfBirthScreen(
                              initialDateOfBirth: dateOfBirth,
                            ),
                          ),
                        );
                      },
                    ),
                  if (vehicleNumbers != null)
                    _buildProfileField(
                      context,
                      icon: Icons.directions_car_outlined,
                      label: 'Vehicle Numbers',
                      value: vehicleNumbers.isEmpty
                          ? 'Not set'
                          : vehicleNumbers.join(', '),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditVehicleNumbersScreen(
                              initialVehicleNumbers: vehicleNumbers,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildProfileField(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF333333)),
        title: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF999999),
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          value,
          style: const TextStyle(
            color: Color(0xFF333333),
            fontSize: 16,
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}

