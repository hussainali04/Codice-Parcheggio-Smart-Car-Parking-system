import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_profile_screen.dart';
import 'full_parking_schema_screen.dart';
import 'camera_feed_screen.dart';
import 'settings_drawer.dart';
import 'reserved_slots_detail_screen.dart';

class OrganizationDashboardScreen extends StatefulWidget {
  const OrganizationDashboardScreen({super.key});

  @override
  State<OrganizationDashboardScreen> createState() => _OrganizationDashboardScreenState();
}

class _OrganizationDashboardScreenState extends State<OrganizationDashboardScreen> {
  bool _isSettingsDrawerOpen = false;
  
  // Hardcoded orgId as specified
  static const String _orgId = 'yj4gE6EGSee65rgA4TA8MDjLMfv1';
  static const String _areaId = 'area_1';

  void _toggleSettingsDrawer() {
    setState(() {
      _isSettingsDrawerOpen = !_isSettingsDrawerOpen;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(_isSettingsDrawerOpen ? Icons.arrow_back : Icons.settings),
          onPressed: _toggleSettingsDrawer,
        ),
        title: const Text(
          'Organization Dashboard',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFFFFA500),
        foregroundColor: Colors.white,
        elevation: 4,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const UserProfileScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('organizations')
                .doc(_orgId)
                .collection('parking_area')
                .doc(_areaId)
                .snapshots(),
            builder: (context, snapshot) {
              // Always show the dashboard UI, even if loading or error
              int totalSlots = 0;
              int freeSlots = 0;
              int occupiedSlots = 0;
              String? errorMessage;

              if (snapshot.connectionState == ConnectionState.waiting) {
                // Show loading but keep UI visible
                errorMessage = 'Loading...';
              } else if (snapshot.hasError) {
                errorMessage = 'Error: ${snapshot.error}';
              } else if (!snapshot.hasData || !snapshot.data!.exists) {
                errorMessage = 'Parking area not found';
              } else {
                final areaData = snapshot.data!.data() as Map<String, dynamic>?;
                totalSlots = (areaData?['total_slots'] ?? 0) as int;
                freeSlots = (areaData?['free_slots'] ?? 0) as int;
                occupiedSlots = (areaData?['occupied_slots'] ?? 0) as int;
              }

              final reservedSlots = snapshot.hasData && snapshot.data!.exists
                  ? ((snapshot.data!.data() as Map<String, dynamic>?)?['reserved_slots'] ?? 0) as int
                  : 0;

              return RefreshIndicator(
                onRefresh: () async {
                  // Force refresh by rebuilding
                  setState(() {});
                },
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Show error message if any, but keep UI visible
                      if (errorMessage != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.orange.withOpacity(0.3)),
                          ),
                          child: Text(
                            errorMessage,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.orange,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      // Parking Stats
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.35, // Increased to prevent overflow
                        children: [
                          _buildStatCard(
                            'Total Slots',
                            totalSlots,
                            Icons.local_parking,
                          ),
                          _buildStatCard(
                            'Available',
                            freeSlots,
                            Icons.check_circle,
                            Colors.green,
                          ),
                          _buildStatCard(
                            'Filled',
                            occupiedSlots,
                            Icons.cancel,
                            Colors.red,
                          ),
                          _buildStatCardWithTap(
                            'Reserved',
                            reservedSlots,
                            Icons.bookmark,
                            Colors.orange,
                            reservedSlots > 0 ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ReservedSlotsDetailScreen(
                                    orgId: _orgId,
                                    areaId: _areaId,
                                  ),
                                ),
                              );
                            } : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      // Action Cards
                      _buildActionCard(
                        'Full Parking Schema',
                        'View all parking areas and slots',
                        Icons.map,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const FullParkingSchemaScreen(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildActionCard(
                        'Camera Feed',
                        'View live camera feeds',
                        Icons.videocam,
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CameraFeedScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          // Settings Drawer Overlay
          if (_isSettingsDrawerOpen)
            GestureDetector(
              onTap: _toggleSettingsDrawer,
              child: Container(
                color: Colors.black.withOpacity(0.3),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SettingsDrawer(
                    onClose: _toggleSettingsDrawer,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, int value, IconData icon, [Color? color]) {
    final iconColor = color ?? const Color(0xFFFFA500);
    final textColor = color ?? const Color(0xFFFFA500);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Icon(icon, size: 24, color: iconColor),
            const SizedBox(height: 6),
            // Number
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value.toString(),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
                maxLines: 1,
              ),
            ),
            const SizedBox(height: 4),
            // Title
            Flexible(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF333333),
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCardWithTap(String title, int value, IconData icon, Color? color, VoidCallback? onTap) {
    final iconColor = color ?? const Color(0xFFFFA500);
    final textColor = color ?? const Color(0xFFFFA500);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Icon(icon, size: 24, color: iconColor),
              const SizedBox(height: 6),
              // Number
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value.toString(),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 4),
              // Title
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF333333),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionCard(String title, String subtitle, IconData icon, VoidCallback onTap) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Icon(icon, color: const Color(0xFFFFA500), size: 24),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
            color: Color(0xFF333333),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF666666),
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: onTap,
      ),
    );
  }
}
