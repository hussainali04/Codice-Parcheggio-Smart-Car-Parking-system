import 'package:flutter/material.dart';

class AppPreferencesScreen extends StatefulWidget {
  const AppPreferencesScreen({super.key});

  @override
  State<AppPreferencesScreen> createState() => _AppPreferencesScreenState();
}

class _AppPreferencesScreenState extends State<AppPreferencesScreen> {
  bool _darkMode = false;
  String _mapViewType = 'Standard';
  double _searchRadius = 5.0;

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
          'App Preferences',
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
                'Dark Mode',
                style: TextStyle(color: Color(0xFF333333)),
              ),
              subtitle: const Text(
                'Switch to dark theme',
                style: TextStyle(color: Color(0xFF999999)),
              ),
              value: _darkMode,
              onChanged: (value) {
                setState(() {
                  _darkMode = value;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Dark mode coming soon')),
                );
              },
              activeColor: const Color(0xFFFFA500),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: cardColor,
            child: Column(
              children: [
                ListTile(
                  title: const Text(
                    'Map View Type',
                    style: TextStyle(color: Color(0xFF333333)),
                  ),
                  subtitle: Text(
                    _mapViewType,
                    style: const TextStyle(color: Color(0xFF999999)),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () => _showMapViewPicker(context),
                ),
                const Divider(),
                ListTile(
                  title: const Text(
                    'Default Search Radius',
                    style: TextStyle(color: Color(0xFF333333)),
                  ),
                  subtitle: Text(
                    '${_searchRadius.toStringAsFixed(1)} km',
                    style: const TextStyle(color: Color(0xFF999999)),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () => _showRadiusPicker(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showMapViewPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select Map View',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildMapViewOption('Standard'),
              _buildMapViewOption('Satellite'),
              _buildMapViewOption('Terrain'),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMapViewOption(String type) {
    return ListTile(
      title: Text(type),
      trailing: _mapViewType == type
          ? const Icon(Icons.check, color: Color(0xFFFFA500))
          : null,
      onTap: () {
        setState(() {
          _mapViewType = type;
        });
        Navigator.pop(context);
      },
    );
  }

  void _showRadiusPicker(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Search Radius'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${_searchRadius.toStringAsFixed(1)} km'),
                  Slider(
                    value: _searchRadius,
                    min: 1.0,
                    max: 20.0,
                    divisions: 19,
                    label: '${_searchRadius.toStringAsFixed(1)} km',
                    onChanged: (value) {
                      setState(() {
                        _searchRadius = value;
                      });
                    },
                    activeColor: const Color(0xFFFFA500),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Search radius set to ${_searchRadius.toStringAsFixed(1)} km'),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFA500),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

