import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class GooglePlacesHelper {
  // Your Google Places API Key
  static const String _apiKey = 'AIzaSyBVybw5KYqj56dTsd7cQyUrCwcAI-elS8A';
  static const String _baseUrl = 'https://maps.googleapis.com/maps/api/place';

  /// Get autocomplete predictions for a search query
  /// Shows all locations (user can search for any location)
  static Future<List<Map<String, dynamic>>> getAutocompletePredictions(
    String query,
  ) async {
    try {
      // URL encode the query
      final encodedQuery = Uri.encodeComponent(query);

      // Use autocomplete API - it returns all types of places
      // Note: If API key has Android app restrictions, you may need to remove them
      // or use Google Places SDK for Android instead
      final url = Uri.parse(
        '$_baseUrl/autocomplete/json?input=$encodedQuery&key=$_apiKey',
      );

      print('Making API request to: ${url.toString().replaceAll(_apiKey, 'API_KEY_HIDDEN')}');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // Debug: print status for troubleshooting
        print('=== Google Places API Response ===');
        print('Status: ${data['status']}');
        print('Full Response: ${response.body}');

        if (data['status'] != 'OK' && data['status'] != 'ZERO_RESULTS') {
          print('API Error Status: ${data['status']}');
          if (data['error_message'] != null) {
            print('Error Message: ${data['error_message']}');
          }
          // Return error info for display
          throw Exception(data['error_message'] ?? 'API Error: ${data['status']}');
        }

        if (data['status'] == 'OK' && data['predictions'] != null) {
          final predictions = List<Map<String, dynamic>>.from(data['predictions']);
          print('Found ${predictions.length} predictions');
          return predictions;
        } else if (data['status'] == 'ZERO_RESULTS') {
          print('Zero results for query: $query');
          return [];
        }
      } else {
        print('HTTP Error: ${response.statusCode}');
        print('Response Body: ${response.body}');
        throw Exception('HTTP Error ${response.statusCode}: ${response.body}');
      }

      return [];
    } catch (e) {
      print('Error in getAutocompletePredictions: $e');
      return [];
    }
  }

  /// Get place details from place_id
  static Future<Map<String, dynamic>?> getPlaceDetails(String placeId) async {
    try {
      final url = Uri.parse(
        '$_baseUrl/details/json?place_id=$placeId&key=$_apiKey&fields=name,formatted_address,geometry',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK' && data['result'] != null) {
          return data['result'] as Map<String, dynamic>;
        }
      }

      return null;
    } catch (e) {
      print('Error in getPlaceDetails: $e');
      return null;
    }
  }

  /// Open Google Maps with navigation to a location
  static Future<void> openGoogleMapsNavigation({
    required double latitude,
    required double longitude,
    double? originLat,
    double? originLng,
    String? placeName,
  }) async {
    // Try multiple URL schemes for better compatibility
    final urls = <Uri>[];

    // If origin is provided, use directions API format
    if (originLat != null && originLng != null) {
      urls.add(
        Uri.parse(
          'https://www.google.com/maps/dir/?api=1&origin=$originLat,$originLng&destination=$latitude,$longitude&travelmode=driving',
        ),
      );
    }

    // Android Google Maps app
    urls.add(
      Uri.parse('google.navigation:q=$latitude,$longitude'),
    );

    // Web URL (fallback)
    urls.add(
      Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude&travelmode=driving',
      ),
    );

    // Alternative format
    urls.add(
      Uri.parse('https://maps.google.com/?daddr=$latitude,$longitude&directionsmode=driving'),
    );

    bool launched = false;
    for (final url in urls) {
      try {
        if (await canLaunchUrl(url)) {
          await launchUrl(url, mode: LaunchMode.externalApplication);
          launched = true;
          break;
        }
      } catch (e) {
        // Try next URL
        continue;
      }
    }

    if (!launched) {
      throw 'Could not launch Google Maps. Please make sure Google Maps is installed.';
    }
  }

  /// Search for nearby parking places
  static Future<List<Map<String, dynamic>>> searchNearbyParking({
    required double latitude,
    required double longitude,
    int radius = 10000, // 10km radius
  }) async {
    try {
      final url = Uri.parse(
        '$_baseUrl/nearbysearch/json?location=$latitude,$longitude&radius=$radius&type=parking&key=$_apiKey',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK' && data['results'] != null) {
          return List<Map<String, dynamic>>.from(data['results']);
        }
      }

      return [];
    } catch (e) {
      print('Error in searchNearbyParking: $e');
      return [];
    }
  }
}


