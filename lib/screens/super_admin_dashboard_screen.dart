import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/admin_helper.dart';
import 'organizations_management_screen.dart';
import 'drivers_management_screen.dart';
import 'blocked_emails_management_screen.dart';
import 'user_profile_screen.dart';
import 'settings_drawer.dart';

class SuperAdminDashboardScreen extends StatefulWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  State<SuperAdminDashboardScreen> createState() =>
      _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState extends State<SuperAdminDashboardScreen> {
  Map<String, dynamic> _stats = {};
  bool _isLoading = true;
  bool _isSettingsDrawerOpen = false;

  @override
  void initState() {
    super.initState();
    _loadStats();
    // Set up listeners to automatically refresh stats when data changes
    _setupListeners();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload stats when screen becomes visible
    _loadStats();
  }

  void _setupListeners() {
    // Listen to drivers collection changes
    FirebaseFirestore.instance
        .collection('drivers')
        .snapshots()
        .listen((_) {
      if (mounted) {
        _loadStats();
      }
    });
    
    // Listen to blocked_emails collection changes
    FirebaseFirestore.instance
        .collection('blocked_emails')
        .snapshots()
        .listen((_) {
      if (mounted) {
        _loadStats();
      }
    });
    
    // Listen to organizations collection changes
    FirebaseFirestore.instance
        .collection('organizations')
        .snapshots()
        .listen((_) {
      if (mounted) {
        _loadStats();
      }
    });
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      final stats = await AdminHelper.getSystemStats();
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading stats: $e');
      setState(() => _isLoading = false);
    }
  }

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
          icon: Icon(
            _isSettingsDrawerOpen ? Icons.arrow_back : Icons.settings,
          ),
          onPressed: _toggleSettingsDrawer,
        ),
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFFFFA500),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const UserProfileScreen()),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _loadStats,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // System Overview Section
                  const Text(
                    'System Overview',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32.0),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.1,
                      children: [
                        _buildStatCard(
                          'Organizations',
                          _stats['total_organizations'] ?? 0,
                          _stats['active_organizations'] ?? 0,
                          Icons.business,
                        ),
                        _buildStatCard(
                          'Drivers',
                          _stats['total_drivers'] ?? 0,
                          _stats['active_drivers'] ?? 0,
                          Icons.people,
                        ),
                        _buildStatCard(
                          'Blocked Emails',
                          _stats['blocked_emails'] ?? 0,
                          null,
                          Icons.block,
                          isBlocked: true,
                        ),
                        _buildStatCard(
                          'Reservations',
                          _stats['total_reservations'] ?? 0,
                          null,
                          Icons.book,
                        ),
                      ],
                    ),
                  const SizedBox(height: 24),
                  // Management Section
                  const Text(
                    'Management',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildActionCard(
                    'Organizations',
                    'Manage all organizations',
                    Icons.business,
                    () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OrganizationsManagementScreen(),
                        ),
                      );
                      _loadStats();
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildActionCard(
                    'Drivers',
                    'Manage all drivers and users',
                    Icons.people,
                    () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DriversManagementScreen(),
                        ),
                      );
                      _loadStats();
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildActionCard(
                    'Blocked Emails',
                    'Manage blocked email addresses',
                    Icons.block,
                    () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const BlockedEmailsManagementScreen(),
                        ),
                      );
                      _loadStats();
                    },
                  ),
                ],
              ),
            ),
          ),
          // Settings Drawer Overlay
          if (_isSettingsDrawerOpen)
            GestureDetector(
              onTap: _toggleSettingsDrawer,
              child: Container(
                color: Colors.black.withOpacity(0.3),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SettingsDrawer(onClose: _toggleSettingsDrawer),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    int value,
    int? activeCount,
    IconData icon, {
    bool isBlocked = false,
  }) {
    final iconColor = isBlocked ? Colors.red : const Color(0xFFFFA500);
    final textColor = isBlocked ? Colors.red : const Color(0xFFFFA500);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: iconColor),
            const SizedBox(height: 6),
            Text(
              value.toString(),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF333333),
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.visible,
              softWrap: true,
            ),
            if (activeCount != null && !isBlocked)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '$activeCount active',
                  style: const TextStyle(fontSize: 9, color: Colors.green),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
          style: const TextStyle(fontSize: 12, color: Color(0xFF666666)),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: onTap,
      ),
    );
  }
}
