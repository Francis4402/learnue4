import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:learnue4/models/channel_model.dart';
import 'package:learnue4/models/video_model.dart';
import 'package:learnue4/utils/key.dart';

class APIService {
  APIService._instantiate();

  static final APIService instance = APIService._instantiate();

  final String _baseUrl = 'www.googleapis.com';

  // Map to store next page tokens for different playlists
  final Map<String, String> _nextPageTokens = {};

  Future<Channel> fetchChannel({required String channelId}) async {
    Map<String, String> parameters = {
      'part': 'snippet, contentDetails, statistics',
      'id': channelId,
      'key': apikey,
    };
    Uri uri = Uri.https(
      _baseUrl,
      '/youtube/v3/channels',
      parameters,
    );
    Map<String, String> headers = {
      HttpHeaders.contentTypeHeader: 'application/json',
    };

    // Get Channel
    var response = await http.get(uri, headers: headers);
    if (response.statusCode == 200) {
      Map<String, dynamic> data = json.decode(response.body)['items'][0];
      Channel channel = Channel.fromMap(data);

      // Reset pagination for this playlist
      _nextPageTokens[channel.uploadPlaylistId] = '';

      // Fetch first batch of videos from uploads playlist
      channel.videos = await fetchVideosFromPlaylist(
        playlistId: channel.uploadPlaylistId,
      );
      return channel;
    } else {
      throw json.decode(response.body)['error']['message'];
    }
  }

  Future<List<Video>> fetchVideosFromPlaylist({required String playlistId}) async {
    // Get the next page token for this specific playlist
    String nextPageToken = _nextPageTokens[playlistId] ?? '';

    Map<String, String> parameters = {
      'part': 'snippet',
      'playlistId': playlistId,
      'maxResults': '50',
      'key': apikey,
    };

    // Only add pageToken if we have one
    if (nextPageToken.isNotEmpty) {
      parameters['pageToken'] = nextPageToken;
    }

    Uri uri = Uri.https(
      _baseUrl,
      '/youtube/v3/playlistItems',
      parameters,
    );
    Map<String, String> headers = {
      HttpHeaders.contentTypeHeader: 'application/json',
    };

    // Get Playlist Videos
    var response = await http.get(uri, headers: headers);
    if (response.statusCode == 200) {
      var data = json.decode(response.body);

      // Update the next page token for this playlist
      _nextPageTokens[playlistId] = data['nextPageToken'] ?? '';

      List<dynamic> videosJson = data['items'];

      // Convert JSON to Video objects
      List<Video> videos = [];
      for (var json in videosJson) {
        videos.add(
          Video.fromMap(json['snippet']),
        );
      }
      return videos;
    } else {
      throw json.decode(response.body)['error']['message'];
    }
  }

  // Method to check if there are more videos to load
  bool hasMoreVideos(String playlistId) {
    return _nextPageTokens[playlistId]?.isNotEmpty ?? false;
  }

  // Method to reset pagination for a playlist
  void resetPagination(String playlistId) {
    _nextPageTokens[playlistId] = '';
  }
}