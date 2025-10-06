import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:learnue4/screen/upload_projects.dart';
import 'package:learnue4/services/api/upload_project_services.dart';



class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _PlayFabDashboardState();
}

class _PlayFabDashboardState extends State<Dashboard> {
  final PlayFabUploadService uploadService = PlayFabUploadService();
  final GlobalKey _fabKey = GlobalKey();

  List<Map<String, dynamic>> projects = [];
  bool isLoading = true;
  bool isSessionInitialized = false;

  Future<void> initializePlayFab() async {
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

  @override
  void initState() {
    super.initState();
    initializePlayFab();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PlayFab Dashboard'),
        actions: [
          if (isSessionInitialized)
            IconButton(
              onPressed: () {
                uploadService.clearSession();
                setState(() {
                  isSessionInitialized = false;
                  projects.clear();
                });
                initializePlayFab();
              },
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh Session',
            ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: isSessionInitialized
          ? FloatingActionButton(
        key: _fabKey,
        onPressed: () {
          final RenderBox fabRenderBox =
          _fabKey.currentContext!.findRenderObject() as RenderBox;
          final fabPosition = fabRenderBox.localToGlobal(Offset.zero);
          final fabSize = fabRenderBox.size;

          showMenu(
            context: context,
            position: RelativeRect.fromLTRB(
              fabPosition.dx,
              fabPosition.dy - 60,
              MediaQuery.of(context).size.width - fabPosition.dx - fabSize.width,
              MediaQuery.of(context).size.height - fabPosition.dy,
            ),
            items: [
              PopupMenuItem(
                child: const ListTile(
                  leading: Icon(Icons.upload),
                  title: Text('Upload Project'),
                ),
                onTap: () => Get.to(
                      () => const UploadProjects(),
                  transition: Transition.circularReveal,
                  duration: const Duration(milliseconds: 1000),
                ),
              ),
            ],
          );
        },
        tooltip: 'Menu',
        child: const Icon(Icons.menu),
      )
          : null,
    );
  }

  Widget _buildBody() {
    if (!isSessionInitialized) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Initializing PlayFab session...'),
          ],
        ),
      );
    }

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Session info
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green),
                      const SizedBox(width: 8),
                      Text(
                        'PlayFab Connected (ID: ${uploadService.playFabId?.substring(0, 8)}...)',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
      
              // Projects section
              Text(
                'Uploaded Projects (${projects.length})',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
      
              if (projects.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Column(
                      children: [
                        Icon(Icons.folder_open, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No projects uploaded yet',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Tap the menu button to upload your first project',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: projects.length,
                  itemBuilder: (context, index) {
                    final project = projects[index];
                    final title = project['title'] ?? 'No Title';
                    final downloadUrl = project['downloadUrl'] ?? 'No url';
                    final imageUrls = project['imageUrls'] ?? 'no url';
                    final createdAt = project['createdAt'] ?? '';
      
                    // Format date
                    String formattedDate = '';
                    if (createdAt.isNotEmpty) {
                      try {
                        final date = DateTime.parse(createdAt);
                        formattedDate = '${date.day}/${date.month}/${date.year}';
                      } catch (e) {
                        formattedDate = 'Unknown date';
                      }
                    }
      
                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: Column(
                          children: [
                            if (imageUrls != 'no url' && imageUrls.isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  imageUrls,
                                  height: 200,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                        height: 200,
                                        decoration: BoxDecoration(
                                          color: Colors.grey[200],
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Center(
                                          child: Icon(Icons.broken_image, size: 64),
                                        ),
                                      ),
                                ),
                              )
                            else
                              Container(
                                height: 150,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                  child: Text('No image available'),
                                ),
                              ),
                            ListTile(
                              title: Text(
                                title,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(downloadUrl),
                                  if (formattedDate.isNotEmpty)
                                    Text(
                                      'Created: $formattedDate',
                                      style: TextStyle(
                                        color: Colors.grey[600],
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                              trailing: CircleAvatar(
                                radius: 22,
                                backgroundColor: Colors.black,
                                child: IconButton(
                                  onPressed: () async {
                                    final shouldDelete =
                                    await Get.defaultDialog<bool>(
                                      title: "Confirm Delete",
                                      middleText:
                                      "Are you sure you want to delete '$title'? This action cannot be undone.",
                                      textCancel: "Cancel",
                                      textConfirm: "Delete",
                                      confirmTextColor: Colors.white,
                                      buttonColor: Colors.red,
                                      cancelTextColor: Colors.blue,
                                      onConfirm: () => Get.back(result: true),
                                      onCancel: () => Get.back(result: false),
                                    );
      
                                    if (shouldDelete == true) {
                                      await uploadService.deleteProject(
                                        context: context,
                                        projectKey: project['_id'],
                                      );
      
                                      if (!mounted) return;
                                      await loadProjects();
                                    }
                                  },
                                  icon: const Icon(Icons.delete_forever_outlined),
                                  color: Colors.white,
                                  tooltip: 'Delete Project',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}