import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/location_permission_handler.dart';
import '../utils/google_places_helper.dart';

class NearbyParkingScreen extends StatefulWidget {
  const NearbyParkingScreen({super.key});

  @override
  State<NearbyParkingScreen> createState() => _NearbyParkingScreenState();
}

class _NearbyParkingScreenState extends State<NearbyParkingScreen> {
  GoogleMapController? _mapController;
  Position? _currentPosition;
  List<Map<String, dynamic>> _parkingPlaces = [];
  bool _isLoading = true;
  bool _hasError = false;
  String? _errorMessage;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    // Wait for widget to be fully built before accessing context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadNearbyParking();
      }
    });
  }

  Future<void> _loadNearbyParking() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = null;
    });

    try {
      // Request location permission
      if (!mounted) return;
      final granted = await LocationPermissionHandler.requestLocationPermission(context);
      if (!granted) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _hasError = true;
            _errorMessage = 'Location permission is required to find nearby parking';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location permission is required to find nearby parking'),
              duration: Duration(seconds: 3),
            ),
          );
        }
        return;
      }

      // Get current location with retry
      Position? position;
      int retries = 0;
      while (position == null && retries < 3) {
        position = await LocationPermissionHandler.getCurrentLocation();
        if (position == null && retries < 2) {
          await Future.delayed(const Duration(seconds: 2));
          retries++;
        } else {
          break;
        }
      }

      if (position == null) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _hasError = true;
            _errorMessage = 'Unable to get your location. Please check your location settings.';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to get your location. Please check your location settings.'),
              duration: Duration(seconds: 3),
            ),
          );
        }
        return;
      }

      if (mounted) {
        setState(() {
          _currentPosition = position;
        });
      }

      // Search for nearby parking
      final parkingPlaces = await GooglePlacesHelper.searchNearbyParking(
        latitude: position.latitude,
        longitude: position.longitude,
        radius: 10000, // 10km radius
      );

      // Calculate distances and sort
      final List<Map<String, dynamic>> sortedParkingPlaces = [];
      for (var place in parkingPlaces) {
        try {
          final geometry = place['geometry'];
          if (geometry == null) continue;
          
          final location = geometry['location'];
          if (location == null) continue;
          
          final lat = location['lat'] as double?;
          final lng = location['lng'] as double?;
          
          if (lat == null || lng == null || _currentPosition == null) continue;
          
          final distance = Geolocator.distanceBetween(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
            lat,
            lng,
          );
          sortedParkingPlaces.add({...place, 'distance': distance});
        } catch (e) {
          print('Error processing parking place: $e');
          continue;
        }
      }

      sortedParkingPlaces.sort((a, b) => (a['distance'] as double).compareTo(b['distance'] as double));

      // Take only the top 5 nearest locations
      final top5ParkingPlaces = sortedParkingPlaces.take(5).toList();

      if (mounted) {
        setState(() {
          _parkingPlaces = top5ParkingPlaces;
          _isLoading = false;
          _hasError = false;
        });
        // Update markers after state is set
        print('📍 Found ${top5ParkingPlaces.length} parking places');
        _updateMarkers();
      }
    } catch (e) {
      print('Error loading nearby parking: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = 'Failed to load nearby parking. Please try again.';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _updateMarkers() {
    if (!mounted || _currentPosition == null) return;
    
    final Set<Marker> newMarkers = {};
    
    // Add user location marker
    print('✅ Adding user location marker at: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}');
    newMarkers.add(
      Marker(
        markerId: const MarkerId('user_location'),
        position: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        infoWindow: const InfoWindow(title: 'Your Location'),
      ),
    );

    // Add parking markers
    print('📍 Adding ${_parkingPlaces.length} parking markers');
    for (var i = 0; i < _parkingPlaces.length; i++) {
      try {
        final place = _parkingPlaces[i];
        final geometry = place['geometry'] as Map<String, dynamic>?;
        if (geometry == null) {
          print('⚠️ Place $i has no geometry');
          continue;
        }
        
        final location = geometry['location'] as Map<String, dynamic>?;
        if (location == null) {
          print('⚠️ Place $i has no location');
          continue;
        }
        
        final lat = location['lat'] as double?;
        final lng = location['lng'] as double?;
        
        if (lat == null || lng == null) {
          print('⚠️ Place $i has invalid lat/lng');
          continue;
        }

        print('✅ Adding parking marker $i at: $lat, $lng');
        newMarkers.add(
          Marker(
            markerId: MarkerId('parking_$i'),
            position: LatLng(lat, lng),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
            infoWindow: InfoWindow(
              title: place['name']?.toString() ?? 'Parking',
              snippet: place['vicinity']?.toString() ?? '',
            ),
          ),
        );
      } catch (e) {
        print('❌ Error adding marker $i: $e');
        continue;
      }
    }
    
    print('📍 Total markers: ${newMarkers.length}');
    
    if (mounted) {
      setState(() {
        _markers = newMarkers;
      });
      
      // Update camera to show all markers after a short delay
      if (_mapController != null && _currentPosition != null) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (_mapController != null && _currentPosition != null && mounted) {
            _mapController!.animateCamera(
              CameraUpdate.newLatLngZoom(
                LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                14.0,
              ),
            );
          }
        });
      }
    }
  }

  double _calculateDistance(double lat, double lng) {
    if (_currentPosition == null) return 0.0;
    return Geolocator.distanceBetween(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      lat,
      lng,
    ) / 1000; // Convert to km
  }

  Future<void> _navigateToParking(double lat, double lng) async {
    // Pass user's current location as origin for proper routing
    await GooglePlacesHelper.openGoogleMapsNavigation(
      latitude: lat,
      longitude: lng,
      originLat: _currentPosition?.latitude,
      originLng: _currentPosition?.longitude,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFFFFA500);
    final Color backgroundColor = const Color(0xFFF5F5F5);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: primaryColor, // Orange AppBar
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Nearby Parking',
          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _hasError || _currentPosition == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_off, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text(_errorMessage ?? 'Location not available'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadNearbyParking,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                        ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Map View (Top Half)
                    Expanded(
                      flex: 2,
                      child: _currentPosition != null
                          ? GoogleMap(
                              key: ValueKey('map_${_markers.length}_${_currentPosition!.latitude}_${_currentPosition!.longitude}'),
                              initialCameraPosition: CameraPosition(
                                target: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                                zoom: 14.0,
                              ),
                              markers: _markers,
                              myLocationEnabled: true,
                              myLocationButtonEnabled: true,
                              mapType: MapType.normal,
                              zoomControlsEnabled: true,
                              compassEnabled: true,
                              onMapCreated: (GoogleMapController controller) {
                                print('🗺️ Map created successfully');
                                _mapController = controller;
                                // Update camera position after map is created
                                Future.delayed(const Duration(milliseconds: 500), () {
                                  if (_mapController != null && _currentPosition != null && mounted) {
                                    _mapController!.animateCamera(
                                      CameraUpdate.newLatLngZoom(
                                        LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                                        14.0,
                                      ),
                                    );
                                    // Update markers after map is ready
                                    if (mounted) {
                                      _updateMarkers();
                                    }
                                  }
                                });
                              },
                              onCameraMoveStarted: () {
                                print('🗺️ Camera moved');
                              },
                              onTap: (LatLng position) {
                                print('🗺️ Map tapped at: ${position.latitude}, ${position.longitude}');
                              },
                            )
                          : const Center(
                              child: Text('Map not available'),
                            ),
                    ),
                    // List View (Bottom Half)
                    Expanded(
                      flex: 2,
                      child: _parkingPlaces.isEmpty
                          ? const Center(
                              child: Text('No parking found nearby'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _parkingPlaces.length,
                              itemBuilder: (context, index) {
                                final place = _parkingPlaces[index];
                                final geometry = place['geometry'] as Map<String, dynamic>?;
                                final location = geometry?['location'] as Map<String, dynamic>?;
                                final lat = location?['lat'] as double? ?? 0.0;
                                final lng = location?['lng'] as double? ?? 0.0;
                                final distance = _calculateDistance(lat, lng);

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: ListTile(
                                    leading: const Icon(
                                      Icons.local_parking,
                                      color: Color(0xFFFFA500),
                                      size: 32,
                                    ),
                                    title: Text(
                                      place['name'] ?? 'Parking',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(place['vicinity'] ?? ''),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${distance.toStringAsFixed(1)} km away',
                                          style: const TextStyle(
                                            color: Color(0xFFFFA500),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.directions, color: Color(0xFFFFA500)),
                                      onPressed: () => _navigateToParking(lat, lng),
                                    ),
                                    onTap: () {
                                      // Center map on this location
                                      _mapController?.animateCamera(
                                        CameraUpdate.newLatLngZoom(
                                          LatLng(lat, lng),
                                          16.0,
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }
}
