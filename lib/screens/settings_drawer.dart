import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'privacy_security_screen.dart';
import 'search_history_screen.dart';
import 'reservation_history_screen.dart';
import 'payment_methods_screen.dart';
import 'notifications_screen.dart';
import 'language_region_screen.dart';
import 'app_preferences_screen.dart';
import 'help_support_screen.dart';
import 'about_screen.dart';
import 'organization_payment_settings_screen.dart';
import 'parking_payments_history_screen.dart';
import '../login_screen.dart';
import '../utils/user_collection_helper.dart';

class SettingsDrawer extends StatefulWidget {
  final VoidCallback onClose;

  const SettingsDrawer({
    super.key,
    required this.onClose,
  });

  @override
  State<SettingsDrawer> createState() => _SettingsDrawerState();
}

class _SettingsDrawerState extends State<SettingsDrawer> {
  String? _userCollection;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserCollection();
  }

  Future<void> _loadUserCollection() async {
    final collection = await UserCollectionHelper.getCurrentUserCollection();
    setState(() {
      _userCollection = collection;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFFFFA500);
    final Color cardColor = Colors.white;
    final Color textColor = const Color(0xFF333333);

    // Only show Search History for drivers
    final showSearchHistory = _userCollection == 'drivers';
    // Show Payment Account settings for organizations
    final showPaymentAccount = _userCollection == 'organizations';
    // Hide Payment Methods for organizations (they have Payment Account instead)
    final showPaymentMethods = _userCollection != 'organizations';

    return Container(
      width: MediaQuery.of(context).size.width * 0.7,
      decoration: BoxDecoration(
        color: cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              border: Border(
                bottom: BorderSide(
                  color: Colors.grey.withOpacity(0.2),
                ),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: widget.onClose,
                  color: textColor,
                ),
                const SizedBox(width: 10),
                const Text(
                  'Settings',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                  ),
                ),
              ],
            ),
          ),
          // Settings List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _buildSettingsItem(
                        context,
                        icon: Icons.lock_outline,
                        title: 'Privacy & Security',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PrivacySecurityScreen(),
                            ),
                          );
                        },
                      ),
                      if (showSearchHistory)
                        _buildSettingsItem(
                          context,
                          icon: Icons.search,
                          title: 'Search History',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SearchHistoryScreen(),
                              ),
                            );
                          },
                        ),
                _buildSettingsItem(
                  context,
                  icon: Icons.calendar_today,
                  title: 'Reservation History',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ReservationHistoryScreen(),
                      ),
                    );
                  },
                ),
                if (showPaymentAccount)
                  _buildSettingsItem(
                    context,
                    icon: Icons.account_balance,
                    title: 'Payment Account',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OrganizationPaymentSettingsScreen(),
                        ),
                      );
                    },
                  ),
                if (showPaymentAccount)
                  _buildSettingsItem(
                    context,
                    icon: Icons.payment,
                    title: 'Parking Payments History',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ParkingPaymentsHistoryScreen(),
                        ),
                      );
                    },
                  ),
                if (showPaymentMethods)
                  _buildSettingsItem(
                    context,
                    icon: Icons.payment,
                    title: 'Payment Methods',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PaymentMethodsScreen(),
                        ),
                      );
                    },
                  ),
                _buildSettingsItem(
                  context,
                  icon: Icons.notifications_outlined,
                  title: 'Notifications',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingsItem(
                  context,
                  icon: Icons.language,
                  title: 'Language & Region',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LanguageRegionScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingsItem(
                  context,
                  icon: Icons.settings_outlined,
                  title: 'App Preferences',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AppPreferencesScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingsItem(
                  context,
                  icon: Icons.help_outline,
                  title: 'Help & Support',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HelpSupportScreen(),
                      ),
                    );
                  },
                ),
                _buildSettingsItem(
                  context,
                  icon: Icons.info_outline,
                  title: 'About',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AboutScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 20),
                // Sign Out
                _buildSettingsItem(
                  context,
                  icon: Icons.logout,
                  title: 'Sign Out',
                  textColor: Colors.red,
                  onTap: () => _showSignOutDialog(context),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? textColor,
  }) {
    final Color defaultTextColor = const Color(0xFF333333);
    return ListTile(
      leading: Icon(icon, color: textColor ?? defaultTextColor),
      title: Text(
        title,
        style: TextStyle(
          color: textColor ?? defaultTextColor,
          fontSize: 16,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: Colors.grey.withOpacity(0.5),
      ),
      onTap: onTap,
    );
  }

  void _showSignOutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Sign Out'),
          content: const Text('Are you sure you want to sign out?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                // Get the root navigator context before closing drawer
                final rootNavigator = Navigator.of(dialogContext, rootNavigator: true);
                widget.onClose();
                await FirebaseAuth.instance.signOut();
                // Navigate using root navigator to ensure it works after drawer closes
                rootNavigator.pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const LoginScreen(),
                  ),
                  (route) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );
  }
}

