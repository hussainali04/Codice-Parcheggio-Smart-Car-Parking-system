import 'package:flutter/material.dart';

class LanguageRegionScreen extends StatefulWidget {
  const LanguageRegionScreen({super.key});

  @override
  State<LanguageRegionScreen> createState() => _LanguageRegionScreenState();
}

class _LanguageRegionScreenState extends State<LanguageRegionScreen> {
  String _selectedLanguage = 'English';
  String _selectedRegion = 'United States';

  final List<String> _languages = [
    'English',
    'Spanish',
    'French',
    'German',
    'Italian',
  ];

  final List<String> _regions = [
    'United States',
    'United Kingdom',
    'Canada',
    'Australia',
    'India',
  ];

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
          'Language & Region',
          style: TextStyle(color: Color(0xFF333333)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: cardColor,
            child: Column(
              children: [
                ListTile(
                  title: const Text(
                    'Language',
                    style: TextStyle(color: Color(0xFF333333)),
                  ),
                  subtitle: Text(
                    _selectedLanguage,
                    style: const TextStyle(color: Color(0xFF999999)),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () => _showLanguagePicker(context),
                ),
                const Divider(),
                ListTile(
                  title: const Text(
                    'Region',
                    style: TextStyle(color: Color(0xFF333333)),
                  ),
                  subtitle: Text(
                    _selectedRegion,
                    style: const TextStyle(color: Color(0xFF999999)),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Colors.grey),
                  onTap: () => _showRegionPicker(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select Language',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ..._languages.map((language) {
                return ListTile(
                  title: Text(language),
                  trailing: _selectedLanguage == language
                      ? const Icon(Icons.check, color: Color(0xFFFFA500))
                      : null,
                  onTap: () {
                    setState(() {
                      _selectedLanguage = language;
                    });
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Language changed to $language')),
                    );
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  void _showRegionPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select Region',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ..._regions.map((region) {
                return ListTile(
                  title: Text(region),
                  trailing: _selectedRegion == region
                      ? const Icon(Icons.check, color: Color(0xFFFFA500))
                      : null,
                  onTap: () {
                    setState(() {
                      _selectedRegion = region;
                    });
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Region changed to $region')),
                    );
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

