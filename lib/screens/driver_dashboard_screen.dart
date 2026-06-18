import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/location_permission_handler.dart';
import '../utils/google_places_helper.dart';
import 'settings_drawer.dart';
import 'user_profile_screen.dart';
import 'nearby_parking_screen.dart';
import 'reservation_screen.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSettingsDrawerOpen = false;
  bool _isSearching = false;
  List<Map<String, dynamic>> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _requestLocationPermission();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Position? _currentPosition;

  Future<void> _requestLocationPermission() async {
    if (!mounted) return;
    
    // Use the centralized location permission handler
    final granted = await LocationPermissionHandler.requestLocationPermission(context);
    if (granted && mounted) {
      // Wait a bit for everything to settle
      await Future.delayed(const Duration(milliseconds: 1000));
      // Get location
      await _getCurrentLocation();
    } else if (mounted) {
      // Show a message that location is needed
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location permission is required for nearby parking features'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }


  Future<void> _getCurrentLocation() async {
    if (!mounted) return;
    
    try {
      // Retry getting location up to 3 times
      Position? position;
      int retries = 0;
      while (position == null && retries < 3 && mounted) {
        position = await LocationPermissionHandler.getCurrentLocation();
        if (position == null && retries < 2) {
          await Future.delayed(const Duration(seconds: 2));
          retries++;
        } else {
          break;
        }
      }
      
      if (position != null && mounted) {
        setState(() {
          _currentPosition = position;
        });
        print('✅ Location obtained: ${position.latitude}, ${position.longitude}');
      }
    } catch (e) {
      print('❌ Error getting location: $e');
    }
  }

  void _onSearchChanged(String query) {
    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    // Real-time search simulation (replace with actual search logic)
    _performSearch(query);
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
      });
      return;
    }

    try {
      // Call Google Places Autocomplete API
      final predictions = await GooglePlacesHelper.getAutocompletePredictions(query);

      if (mounted && _searchController.text == query) {
        // Save search to history
        final user = FirebaseAuth.instance.currentUser;
        if (user != null && predictions.isNotEmpty) {
          try {
            await FirebaseFirestore.instance.collection('search_history').add({
              'user_id': user.uid,
              'location': query,
              'timestamp': FieldValue.serverTimestamp(),
            });
          } catch (e) {
            // Handle error silently
          }
        }

        setState(() {
          _searchResults = predictions.map((prediction) {
            return {
              'place_id': prediction['place_id'],
              'name': prediction['description'] ?? '',
              'main_text': prediction['structured_formatting']?['main_text'] ?? '',
              'secondary_text': prediction['structured_formatting']?['secondary_text'] ?? '',
            };
          }).toList();
          _isSearching = false;
        });
        
        // If no results, show message
        if (predictions.isEmpty && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No locations found. Try a different search.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      print('Search Error: $e');
      if (mounted) {
        setState(() {
          _isSearching = false;
          _searchResults = [];
        });
        
        // Show error message to user
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Search error: $e'),
            duration: const Duration(seconds: 4),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Handle search submit (when user presses enter)
  Future<void> _handleSearchSubmit(String query) async {
    // First try to get predictions
    final predictions = await GooglePlacesHelper.getAutocompletePredictions(query);
    
    if (predictions.isNotEmpty) {
      // If we have predictions, use the first one
      final firstResult = {
        'place_id': predictions[0]['place_id'],
        'name': predictions[0]['description'] ?? '',
        'main_text': predictions[0]['structured_formatting']?['main_text'] ?? '',
        'secondary_text': predictions[0]['structured_formatting']?['secondary_text'] ?? '',
      };
      
      // Open Google Maps with this location
      _onSearchResultTap(firstResult);
    } else {
      // If no predictions, try to search using geocoding
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location not found. Please select from suggestions above.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _onSearchResultTap(Map<String, dynamic> result) async {
    // Show loading
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    try {
      // Get place details to get coordinates
      final placeDetails = await GooglePlacesHelper.getPlaceDetails(
        result['place_id'],
      );

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
      }

      if (placeDetails != null) {
        final geometry = placeDetails['geometry'];
        final location = geometry['location'];
        final lat = location['lat'] as double;
        final lng = location['lng'] as double;

        // Open Google Maps with navigation
        await GooglePlacesHelper.openGoogleMapsNavigation(
          latitude: lat,
          longitude: lng,
          placeName: result['name'],
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not get location details. Please try again.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog if still open
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _toggleSettingsDrawer() {
    setState(() {
      _isSettingsDrawerOpen = !_isSettingsDrawerOpen;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFFFFA500);
    final Color backgroundColor = const Color(0xFFF5F5F5);
    final Color cardColor = Colors.white;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: Stack(
        children: [
          // Main Content - Wrapped in SingleChildScrollView to fix overflow
          SingleChildScrollView(
            child: Column(
              children: [
              // AppBar
              Container(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top,
                  left: 16,
                  right: 16,
                  bottom: 12,
                ),
                color: primaryColor, // Orange background like the buttons
                child: Row(
                  children: [
                    // Settings Icon
                    IconButton(
                      icon: Icon(
                        _isSettingsDrawerOpen ? Icons.arrow_back : Icons.settings,
                        color: Colors.white, // White icon for orange background
                      ),
                      onPressed: _toggleSettingsDrawer,
                    ),
                    const SizedBox(width: 8),
                    // App Title - Eye-catching, one line
                    const Expanded(
                      child: Text(
                        'Codice Parcheggio',
                        style: TextStyle(
                          fontSize: 22, // Slightly smaller font
                          fontWeight: FontWeight.bold,
                          color: Colors.white, // White text for orange background
                          letterSpacing: 0.5, // Better readability
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1, // Ensure one line
                        overflow: TextOverflow.ellipsis, // Handle overflow gracefully
                      ),
                    ),
                    const SizedBox(width: 8),
                    // User Profile - Icon only (no text)
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UserProfileScreen(),
                          ),
                        );
                      },
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.white.withOpacity(0.3), // Semi-transparent white for orange background
                        child: const Icon(
                          Icons.person,
                          color: Colors.white, // White icon
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Search Bar
              Container(
                padding: const EdgeInsets.all(16),
                color: cardColor,
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search location',
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF999999)),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Color(0xFF999999)),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _isSearching = false;
                                _searchResults = [];
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.withOpacity(0.3)),
                    ),
                    filled: true,
                    fillColor: backgroundColor,
                  ),
                  onChanged: _onSearchChanged,
                  onSubmitted: (value) {
                    // When user presses enter/search, try to open Google Maps directly
                    if (value.isNotEmpty) {
                      _handleSearchSubmit(value);
                    }
                  },
                ),
              ),
              // Search Results (if searching)
              if (_isSearching || _searchResults.isNotEmpty)
                Container(
                  color: cardColor,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      if (_isSearching)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        )
                      else
                        ..._searchResults.map((result) {
                          return InkWell(
                            onTap: () => _onSearchResultTap(result),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.location_on,
                                    color: Color(0xFFFFA500),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          result['main_text'] ?? result['name'] ?? '',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF333333),
                                          ),
                                        ),
                                        if (result['secondary_text'] != null && 
                                            result['secondary_text'].toString().isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Text(
                                              result['secondary_text'],
                                              style: const TextStyle(
                                                color: Color(0xFF999999),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      const Divider(),
                    ],
                  ),
                ),
              // Horizontal Parking Image
              Container(
                width: double.infinity,
                height: 200,
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/parking_image.jpeg',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[300],
                        child: const Center(
                          child: Icon(Icons.local_parking, size: 60, color: Colors.grey),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // Action Buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildActionButton(
                        context,
                        icon: Icons.near_me,
                        label: 'Nearby Parking',
                        onTap: () async {
                          // Ensure we have location before navigating
                          if (_currentPosition == null) {
                            await _requestLocationPermission();
                            if (_currentPosition == null) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Location permission is required for Nearby Parking'),
                                  ),
                                );
                              }
                              return;
                            }
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NearbyParkingScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildActionButton(
                        context,
                        icon: Icons.calendar_today,
                        label: 'Reserve Parking',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ReservationScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              ],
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

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFFFA500),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 32),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

