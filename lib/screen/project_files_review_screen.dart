import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:learnue4/services/api/upload_project_services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';


class ProjectFilesReview extends StatefulWidget {
  const ProjectFilesReview({super.key});

  @override
  State<ProjectFilesReview> createState() => _ProjectFilesReviewState();
}

class _ProjectFilesReviewState extends State<ProjectFilesReview> {
  final PlayFabUploadService uploadService = PlayFabUploadService();
  List<dynamic> projects = [];

  bool isLoading = true;
  RewardedAd? _rewardedAd;
  bool _isRewardedAdReady = false;
  bool isSessionInitialized = false;

  // Replace with your actual AdMob Ad Unit ID
  // For testing, use the test ad unit ID
  static const String _rewardedAdUnitId = 'ca-app-pub-1936698532166624/1489384753';


  Future<void> initializePlayFab() async {
    // You can use device ID, user ID, or any unique identifier
    // For demo purposes, using a simple timestamp-based ID
    final customId = 'user_${DateTime.now().millisecondsSinceEpoch}';

    final success = await uploadService.initializeSession(
      customId: customId,
      displayName: 'Flutter User',
    );

    setState(() {
      isSessionInitialized = success;
    });

    if (success) {
      await loadProjects();
    } else {
      Get.snackbar(
        'Error',
        'Failed to initialize PlayFab session',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> loadProjects() async {
    if (!isSessionInitialized) {
      setState(() {
        isLoading = false;
      });
      return;
    }

    try {
      final fetchedProjects = await uploadService.getProjects(context: context);
      setState(() {
        projects = fetchedProjects;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      Get.snackbar(
        'Error',
        'Failed to load projects: ${e.toString()}',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          print('Rewarded ad loaded.');
          _rewardedAd = ad;
          _isRewardedAdReady = true;
          _setRewardedAdCallbacks();
        },
        onAdFailedToLoad: (LoadAdError error) {
          print('Rewarded ad failed to load: $error');
          _rewardedAd = null;
          _isRewardedAdReady = false;
          // Retry loading the ad after a delay
          Future.delayed(const Duration(seconds: 5), () {
            _loadRewardedAd();
          });
        },
      ),
    );
  }

  void _setRewardedAdCallbacks() {
    _rewardedAd?.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (RewardedAd ad) {
        print('Rewarded ad showed full screen content.');
      },
      onAdDismissedFullScreenContent: (RewardedAd ad) {
        print('Rewarded ad dismissed full screen content.');
        ad.dispose();
        _rewardedAd = null;
        _isRewardedAdReady = false;
        // Preload the next ad
        _loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (RewardedAd ad, AdError error) {
        print('Rewarded ad failed to show full screen content: $error');
        ad.dispose();
        _rewardedAd = null;
        _isRewardedAdReady = false;
        // Preload the next ad
        _loadRewardedAd();
      },
    );
  }

  void _showRewardedAd(String downloadUrl) {
    if (_rewardedAd != null && _isRewardedAdReady) {
      _rewardedAd?.show(
        onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
          print('User earned reward: ${reward.amount} ${reward.type}');
          // User watched the ad successfully, proceed with download
          _launchUrl(downloadUrl);
          Get.snackbar(
            'Reward Earned!',
            'Thanks for watching the ad. Download starting...',
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        },
      );
    } else {
      // If ad is not ready, show a loading message and try to download anyway
      Get.snackbar(
        'Ad Not Ready',
        'Download will start without ad reward.',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
      _launchUrl(downloadUrl);
    }
  }

  Future<void> _launchUrl(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        Get.snackbar('Error', 'Could not launch $url');
      }
    } catch (e) {
      Get.snackbar('Error', 'Invalid URL: $url');
    }
  }

  void _showDownloadDialog(String downloadUrl, String projectTitle) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(
                Icons.download,
                color: Theme.of(context).primaryColor,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Download Project',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ),
            ],
          ),
          content: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ready to download "$projectTitle"?',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.video_collection,
                        color: Colors.blue.shade600,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Watch rewarded ads to download this project for free!',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.blue.shade800,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_isRewardedAdReady) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.orange.shade600,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Ad is loading... You can still download without watching an ad.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: const Text(
                'Close',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                _showRewardedAd(downloadUrl);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(
                Icons.download,
                size: 20,
              ),
              label: const Text(
                'Download',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleDownload(String downloadUrl, String projectTitle) async {
    if (downloadUrl == 'No Url' || downloadUrl.isEmpty) {
      Get.snackbar('Error', 'Download URL not available');
      return;
    }

    _showDownloadDialog(downloadUrl, projectTitle);
  }


  @override
  void initState() {
    super.initState();
    loadProjects();
    _loadRewardedAd();
    initializePlayFab();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Game Projects'),
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
            child: SingleChildScrollView(
                    child: Padding(
            padding: const EdgeInsets.all(16),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: projects.length,
              itemBuilder: (context, index) {
                final project = projects[index];
                final title = project['title'] ?? 'No Title';
                final downloadUrl = project['downloadUrl'] ?? 'No Url';
                final imageUrls = project['imageUrls'] ?? "No Url";
            
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Column(
                      children: [
                        if (imageUrls != 'no url' && imageUrls.isNotEmpty)
                          Image.network(
                            imageUrls,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.broken_image, size: 200),
                          )
                        else
                          Container(
                            height: 150,
                            color: Colors.grey[200],
                            child: const Center(
                                child: Text('No image available')),
                          ),
                        ListTile(
                          title: Text(
                            title,
                            style: const TextStyle(fontSize: 20),
                          ),
                          trailing: Wrap(
                            children: [
                              CircleAvatar(
                                radius: 25,
                                backgroundColor: _isRewardedAdReady ? Colors.blue : Colors.red,
                                child: IconButton(
                                  onPressed: () => _handleDownload(downloadUrl, title),
                                  icon: Stack(
                                    children: [
                                      const Icon(Icons.download, color: Colors.white,),
                                      if (_isRewardedAdReady)
                                        Positioned(
                                          right: 0,
                                          top: 0,
                                          child: Container(
                                            width: 8,
                                            height: 8,
                                            decoration: const BoxDecoration(
                                              color: Colors.yellow,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                    ],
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
              },
            ),
                    ),
                  ),
          ),
    );
  }


  @override
  void dispose() {
    _rewardedAd?.dispose();
    super.dispose();
  }
}