import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import 'package:flutter/material.dart';

class PlayFabUploadService {
  // Replace with your PlayFab Title ID
  static const String titleId = "19824E";
  static const String playfabUrl = "https://$titleId.playfabapi.com";
  static const String playfabUrlGet = "https://$titleId.playfabapi.com/Admin/GetTitleData";
  static const String playfabUrlPost = "https://$titleId.playfabapi.com/Admin/SetTitleData";
  static const String developerScrectKey = "WEMDJ463P1GBCT6B84UK1MP1Y5Z49MINYU89KWNEOUQKC1SSGQ";

  // Store session ticket after login
  String? _sessionTicket;
  String? _playFabId;

  // Initialize PlayFab session (call this first)
  Future<bool> initializeSession({
    required String customId,
    String? displayName,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$playfabUrl/Client/LoginWithCustomID'),
        headers: {
          'Content-Type': 'application/json',
          'X-PlayFabSDK': 'FlutterSDK-1.0.0',
        },
        body: jsonEncode({
          'TitleId': titleId,
          'CustomId': customId,
          'CreateAccount': true,
          'InfoRequestParameters': {
            'GetUserAccountInfo': true,
            'GetUserInventory': false,
            'GetUserVirtualCurrency': false,
            'GetUserData': true,
            'GetUserReadOnlyData': false,
            'GetCharacterInventories': false,
            'GetCharacterList': false,
            'GetPlayerStatistics': false,
            'GetPlayerProfile': false
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['code'] == 200) {
          _sessionTicket = data['data']['SessionTicket'];
          _playFabId = data['data']['PlayFabId'];

          // Set display name if provided
          if (displayName != null) {
            await _updateDisplayName(displayName);
          }

          return true;
        }
      }
      return false;
    } catch (e) {
      print('PlayFab initialization error: $e');
      return false;
    }
  }

  Future<void> _updateDisplayName(String displayName) async {
    if (_sessionTicket == null) return;

    try {
      await http.post(
        Uri.parse('$playfabUrl/Client/UpdateUserTitleDisplayName'),
        headers: {
          'Content-Type': 'application/json',
          'X-Authorization': _sessionTicket!,
        },
        body: jsonEncode({
          'DisplayName': displayName,
        }),
      );
    } catch (e) {
      print('Error updating display name: $e');
    }
  }

  Future<void> uploadProject({
    required BuildContext context,
    required String title,
    required String downloadUrl,
    required String imageUrls,
  }) async {

    String generateRandomProjectId([int length = 10]) {
      const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
      final rand = Random();
      return 'learnue4_${List.generate(length, (_) => chars[rand.nextInt(chars.length)]).join()}';
    }

    if (_sessionTicket == null) {
      Get.snackbar(
        'Error',
        'Please initialize PlayFab session first',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    try {
      if (imageUrls.isEmpty) {
        throw Exception('Please provide at least one image URL');
      }

      // Generate a unique key for the project
      final projectKey = generateRandomProjectId();

      final projectData = {
        'title': title,
        'downloadUrl': downloadUrl,
        'imageUrls': imageUrls,
        'createdAt': DateTime.now().toIso8601String(),
      };

      final response = await http.post(
        Uri.parse(playfabUrlPost),
        headers: {
          'Content-Type': 'application/json',
          'X-SecretKey': developerScrectKey,
        },
        body: jsonEncode({
          'Key': projectKey,
          'Value': jsonEncode(projectData),
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['code'] == 200) {
          Get.snackbar(
            "Success",
            "Project uploaded successfully",
            snackPosition: SnackPosition.TOP,
            backgroundColor: Colors.black45,
            colorText: Colors.white,
          );
        } else {
          throw Exception('PlayFab error: ${data['errorMessage']}');
        }
      } else {
        throw Exception('Failed to upload project');
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Error uploading project: ${e.toString()}',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> deleteProject({
    required BuildContext context,
    required String projectKey,
  }) async {
    if (_sessionTicket == null) {
      Get.snackbar(
        'Error',
        'Please initialize PlayFab session first',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    try {
      final response = await http.post(
        Uri.parse(playfabUrlPost),
        headers: {
          'Content-Type': 'application/json',
          'X-SecretKey': developerScrectKey,
        },
        body: jsonEncode({
          'Key': projectKey,
          'Value': null,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['code'] == 200 && data['status'] == 'OK') {
          Get.snackbar(
            "Success",
            "Project deleted successfully",
            snackPosition: SnackPosition.TOP,
            backgroundColor: Colors.black45,
            colorText: Colors.white,
          );
        } else {
          throw Exception('PlayFab error: ${data['errorMessage'] ?? 'Unknown error'}');
        }
      } else {
        throw Exception('Failed to delete project. HTTP ${response.statusCode}');
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Error deleting project: ${e.toString()}',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }



  Future<List<Map<String, dynamic>>> getProjects({
    required BuildContext context,
  }) async {
    if (_sessionTicket == null) {
      throw Exception('Please initialize PlayFab session first');
    }

    try {
      final response = await http.post(
        Uri.parse(playfabUrlGet),
        headers: {
          'Content-Type': 'application/json',
          'X-SecretKey': developerScrectKey,
        },
        body: jsonEncode({
          'Keys': [],
        }),
      );

      print(response.body);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Check for PlayFab success response structure
        if (data['code'] == 200 && data['status'] == 'OK') {
          final titleData = data['data']['Data'] as Map<String, dynamic>?;
          final List<Map<String, dynamic>> projects = [];

          if (titleData != null) {
            titleData.forEach((key, value) {
              if (key.startsWith('learnue4_')) {
                try {
                  // PlayFab stores title data as strings, so we need to parse the JSON
                  final projectData = jsonDecode(value) as Map<String, dynamic>;
                  projectData['_id'] = key;
                  projects.add(projectData);
                } catch (e) {
                  print('Error parsing project data for key $key: $e');
                }
              }
            });
          }

          // Sort by creation date (newest first)
          projects.sort((a, b) {
            final aDate = DateTime.tryParse(a['createdAt'] ?? '') ?? DateTime.now();
            final bDate = DateTime.tryParse(b['createdAt'] ?? '') ?? DateTime.now();
            return bDate.compareTo(aDate);
          });

          return projects;
        } else {
          // Handle PlayFab error response
          final errorMessage = data['errorMessage'] ?? data['error'] ?? 'Unknown PlayFab error';
          throw Exception('PlayFab error: $errorMessage');
        }
      } else {
        throw Exception('HTTP ${response.statusCode}: Failed to load projects');
      }
    } catch (e) {
      print('Error in getProjects: $e');

      Get.snackbar(
        'Error',
        'Failed to load projects: ${e.toString()}',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
      rethrow;
    }
  }

  // Additional utility methods

  Future<List<Map<String, dynamic>>> getAllPublicProjects({
    required BuildContext context,
  }) async {

    return await getProjects(context: context);
  }

  bool get isSessionActive => _sessionTicket != null;

  String? get playFabId => _playFabId;

  void clearSession() {
    _sessionTicket = null;
    _playFabId = null;
  }
}