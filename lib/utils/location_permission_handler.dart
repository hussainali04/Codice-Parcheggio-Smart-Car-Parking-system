import 'dart:async';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';

class LocationPermissionHandler {
  /// Checks and requests location permission if needed
  /// Returns true if permission granted AND location services enabled, false otherwise
  /// Only shows dialogs when user action is actually needed
  static Future<bool> requestLocationPermission(BuildContext context) async {
    // Step 1: Check location services FIRST (before permission check)
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Location services are off - show dialog to turn on
      if (context.mounted) {
        final shouldOpenSettings = await _showEnableLocationDialog(context);
        if (!shouldOpenSettings) {
          return false;
        }
        
        // Wait for user to return from settings and enable location
        // Check every second for up to 60 seconds
        int attempts = 0;
        while (attempts < 60 && context.mounted) {
          await Future.delayed(const Duration(seconds: 1));
          serviceEnabled = await Geolocator.isLocationServiceEnabled();
          if (serviceEnabled) {
            // Location services enabled, now check permission
            break;
          }
          attempts++;
        }
        
        if (!serviceEnabled) {
          return false;
        }
      } else {
        return false;
      }
    }

    // Step 2: Check permission status
    PermissionStatus status = await Permission.location.status;

    // If permission is already granted and services enabled - perfect!
    if (status.isGranted && serviceEnabled) {
      return true;
    }

    // Permission not granted - need to request it
    if (status.isDenied) {
      // Show dialog explaining why location is needed
      if (context.mounted) {
        final shouldRequest = await _showLocationPermissionDialog(context);
        if (!shouldRequest) {
          return false;
        }
      }

      // Request permission
      status = await Permission.location.request();
      
      if (status.isGranted) {
        // Permission granted, wait a moment for system to register
        await Future.delayed(const Duration(milliseconds: 800));
        
        // Double-check location services are still enabled
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          // Permission granted but location services got turned off
          if (context.mounted) {
            final shouldOpenSettings = await _showEnableLocationDialog(context);
            if (!shouldOpenSettings) {
              return false;
            }
            
            // Wait for user to return from settings and enable location
            int attempts = 0;
            while (attempts < 60 && context.mounted) {
              await Future.delayed(const Duration(seconds: 1));
              serviceEnabled = await Geolocator.isLocationServiceEnabled();
              if (serviceEnabled) {
                break;
              }
              attempts++;
            }
            
            return serviceEnabled;
          }
          return false;
        }
        // Both granted and enabled - perfect!
        return true;
      }
    }

    // Permission permanently denied
    if (status.isPermanentlyDenied) {
      if (context.mounted) {
        await _showOpenSettingsDialog(context);
      }
      return false;
    }

    return false;
  }

  static Future<bool> _showLocationPermissionDialog(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Location Permission Required'),
          content: const Text(
            'This app needs access to your location to find nearby parking spots and provide accurate directions. Please allow location access.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFA500),
                foregroundColor: Colors.white,
              ),
              child: const Text('Allow'),
            ),
          ],
        );
      },
    ) ?? false;
  }

  static Future<bool> _showEnableLocationDialog(BuildContext context) async {
    bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Turn On Location'),
          content: const Text(
            'Location services are disabled. Please enable location services in your device settings to use this app. Tap "Open Settings" to turn on location.\n\nAfter enabling location, return to this app.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop(true);
                // Open location settings - this will take user to device location settings
                try {
                  await Geolocator.openLocationSettings();
                } catch (e) {
                  print('Error opening location settings: $e');
                  // Fallback: try opening app settings
                  await openAppSettings();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFA500),
                foregroundColor: Colors.white,
              ),
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  static Future<void> _showOpenSettingsDialog(BuildContext context) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Location Permission Denied'),
          content: const Text(
            'Location permission has been permanently denied. Please enable it in app settings.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                openAppSettings();
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFA500),
                foregroundColor: Colors.white,
              ),
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
  }

  /// Get current location (silently, no dialogs)
  /// Returns Position if successful, null otherwise
  static Future<Position?> getCurrentLocation() async {
    try {
      // Check location services first
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('❌ Location services are disabled');
        return null;
      }

      // Check permission
      PermissionStatus permission = await Permission.location.status;
      if (!permission.isGranted) {
        print('❌ Location permission not granted: $permission');
        return null;
      }

      print('✅ Getting current location...');
      
      // Get location with timeout and better accuracy settings
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
        forceAndroidLocationManager: false, // Use GPS if available
      ).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          print('❌ Location request timed out');
          throw TimeoutException('Location request timed out');
        },
      );

      print('✅ Location obtained: ${position.latitude}, ${position.longitude}');
      print('   Accuracy: ${position.accuracy}m');
      return position;
    } on TimeoutException catch (e) {
      print('❌ Timeout getting location: $e');
      // Try with lower accuracy as fallback
      try {
        print('🔄 Retrying with lower accuracy...');
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
          timeLimit: const Duration(seconds: 10),
        );
        print('✅ Location obtained (lower accuracy): ${position.latitude}, ${position.longitude}');
        return position;
      } catch (retryError) {
        print('❌ Retry also failed: $retryError');
        return null;
      }
    } on LocationServiceDisabledException catch (e) {
      print('❌ Location services disabled: $e');
      return null;
    } on PermissionDeniedException catch (e) {
      print('❌ Permission denied: $e');
      return null;
    } catch (e) {
      print('❌ Error getting location: $e');
      return null;
    }
  }
}
