import 'package:flutter/material.dart';
import 'package:learnue4/models/channel_model.dart';
import 'package:learnue4/models/video_model.dart';
import 'package:learnue4/services/api/channel_api.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Channel? _channel;
  late BannerAd? _bannerAd;

  bool isBannerAdReady = false;
  bool isInterstitialAdReady = false;
  bool _isLoading = false;
  bool _isLoadingMore = false; // Added separate loading state for pagination
  bool _isSearching = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _bannerAd = BannerAd(
        size: AdSize.banner,
        adUnitId: '',
        listener: BannerAdListener(onAdLoaded: (_) {
          setState(() {
            isBannerAdReady = true;
          });
        }, onAdFailedToLoad: (ad, error) {
          isBannerAdReady = false;
          ad.dispose();
        }),
        request: const AdRequest())
      ..load();

    _initChannel();
  }



  Future<void> _initChannel() async {
    setState(() {
      _isLoading = true;
    });

    try {
      Channel channel = await APIService.instance.fetchChannel(
          channelId: '');

      setState(() {
        _channel = channel;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _openVideoOnYouTube(String videoId) async {
    final Uri youtubeAppUri = Uri.parse('vnd.youtube://watch?v=$videoId');
    final Uri youtubeWebUri =
    Uri.parse('https://www.youtube.com/watch?v=$videoId');

    if (await canLaunchUrl(youtubeAppUri)) {
      await launchUrl(youtubeAppUri, mode: LaunchMode.externalApplication);
    } else {
      await launchUrl(youtubeWebUri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildVideo(Video video) {
    return GestureDetector(
      onTap: () => _openVideoOnYouTube(video.id),
      child: SafeArea(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
          padding: const EdgeInsets.all(10.0),
          height: 320,
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Colors.black54,
                offset: Offset(0, 2),
                blurRadius: 6.0,
              ),
            ],
          ),
          child: Column(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  video.thumbnailUrl,
                  width: double.infinity,
                  height: 200.0,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 25.0),
              Expanded(
                child: Text(
                  video.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18.0,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _loadMoreVideos() async {
    if (_channel == null || _isLoadingMore) return;

    // Check if we've already loaded all videos
    if (_channel!.videos.length >= int.parse(_channel!.videoCount)) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      List<Video> moreVideos = await APIService.instance
          .fetchVideosFromPlaylist(playlistId: _channel!.uploadPlaylistId);

      // Only add videos if we got new ones
      if (moreVideos.isNotEmpty) {
        setState(() {
          _channel!.videos.addAll(moreVideos);
        });
      }
    } catch (e) {
      print('Error loading more videos: $e');
    } finally {
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  List<Video> get _filteredVideos {
    if (_searchQuery.isEmpty) {
      return _channel?.videos ?? [];
    }
    return _channel!.videos
        .where((video) =>
        video.title.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: _isSearching
              ? TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Search videos...',
              hintStyle: TextStyle(color: Colors.white60),
              border: InputBorder.none,
            ),
            style: const TextStyle(color: Colors.white),
            onChanged: (query) {
              setState(() {
                _searchQuery = query;
              });
            },
          )
              : const Text('Learn UE4'),
        ),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Banner Ad at the top
          if (isBannerAdReady && _bannerAd != null)
            SizedBox(
              height: _bannerAd!.size.height.toDouble(),
              width: double.infinity,
              child: AdWidget(ad: _bannerAd!),
            ),

          // Main content
          Expanded(
            child: _channel == null || _isLoading
                ? ListView.builder(
              itemCount: 10, // Reduced skeleton count for better UX
              itemBuilder: (context, index) {
                return Skeletonizer(
                  enabled: true,
                  child: _buildVideo(Video(
                    id: '',
                    title: 'Loading video title placeholder...',
                    thumbnailUrl:
                    'https://res.cloudinary.com/dse9babc4/image/upload/v1741417182/forthumbnailloading_www8jv.png',
                    channelTitle: 'learn ue4',
                  )),
                );
              },
            )
                : NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification scrollDetails) {
                // Trigger load more when user scrolls near the bottom
                if (!_isLoadingMore &&
                    _channel!.videos.length < int.parse(_channel!.videoCount) &&
                    scrollDetails.metrics.pixels >=
                        scrollDetails.metrics.maxScrollExtent - 200) {
                  _loadMoreVideos();
                }
                return false;
              },
              child: ListView.builder(
                itemCount: _filteredVideos.length + (_isLoadingMore ? 1 : 0),
                itemBuilder: (BuildContext context, int index) {
                  // Show loading indicator at the bottom while loading more
                  if (index == _filteredVideos.length && _isLoadingMore) {
                    return Container(
                      padding: const EdgeInsets.all(20),
                      child: const Center(
                        child: CircularProgressIndicator(
                          color: Colors.white,
                        ),
                      ),
                    );
                  }

                  Video video = _filteredVideos[index];
                  return _buildVideo(video);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _searchController.dispose();
    super.dispose();
  }
}