import 'package:flutter/material.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _bookingReminders = true;
  bool _parkingAvailability = true;
  bool _promotionalNotifications = false;
  bool _pushNotifications = true;

  @override
  Widget build(BuildContext context) {
    final Color backgroundColor = const Color(0xFFF5F5F5);
    final Color cardColor = Colors.white;
    final Color textColor = const Color(0xFF333333);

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
          'Notifications',
          style: TextStyle(color: Color(0xFF333333)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: cardColor,
            child: SwitchListTile(
              title: const Text(
                'Push Notifications',
                style: TextStyle(color: Color(0xFF333333)),
              ),
              subtitle: const Text(
                'Enable or disable all push notifications',
                style: TextStyle(color: Color(0xFF999999)),
              ),
              value: _pushNotifications,
              onChanged: (value) {
                setState(() {
                  _pushNotifications = value;
                });
              },
              activeColor: const Color(0xFFFFA500),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: cardColor,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text(
                    'Booking Reminders',
                    style: TextStyle(color: Color(0xFF333333)),
                  ),
                  subtitle: const Text(
                    'Get reminders about your upcoming bookings',
                    style: TextStyle(color: Color(0xFF999999)),
                  ),
                  value: _bookingReminders,
                  onChanged: _pushNotifications
                      ? (value) {
                          setState(() {
                            _bookingReminders = value;
                          });
                        }
                      : null,
                  activeColor: const Color(0xFFFFA500),
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text(
                    'Parking Availability Alerts',
                    style: TextStyle(color: Color(0xFF333333)),
                  ),
                  subtitle: const Text(
                    'Get notified when parking spots become available',
                    style: TextStyle(color: Color(0xFF999999)),
                  ),
                  value: _parkingAvailability,
                  onChanged: _pushNotifications
                      ? (value) {
                          setState(() {
                            _parkingAvailability = value;
                          });
                        }
                      : null,
                  activeColor: const Color(0xFFFFA500),
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text(
                    'Promotional Notifications',
                    style: TextStyle(color: Color(0xFF333333)),
                  ),
                  subtitle: const Text(
                    'Receive offers and promotional updates',
                    style: TextStyle(color: Color(0xFF999999)),
                  ),
                  value: _promotionalNotifications,
                  onChanged: _pushNotifications
                      ? (value) {
                          setState(() {
                            _promotionalNotifications = value;
                          });
                        }
                      : null,
                  activeColor: const Color(0xFFFFA500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

