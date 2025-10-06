import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:learnue4/screen/dashboard.dart';
import 'package:learnue4/services/api/upload_project_services.dart';


class UploadProjects extends StatefulWidget {
  const UploadProjects({super.key});

  @override
  State<UploadProjects> createState() => _UploadProjectsState();
}

class _UploadProjectsState extends State<UploadProjects> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController titleController = TextEditingController();
  final TextEditingController projectUrlController = TextEditingController();
  final TextEditingController uploadImageUrlController = TextEditingController();

  final PlayFabUploadService uploadService = PlayFabUploadService();

  bool isUploading = false;
  bool isSessionInitialized = false;
  bool isInitializing = true;

  @override
  void initState() {
    super.initState();
    _initializePlayFab();
  }

  Future<void> _initializePlayFab() async {
    // Check if session is already active
    if (uploadService.isSessionActive) {
      setState(() {
        isSessionInitialized = true;
        isInitializing = false;
      });
      return;
    }

    // Initialize new session
    final customId = 'user_${DateTime.now().millisecondsSinceEpoch}';
    final success = await uploadService.initializeSession(
      customId: customId,
      displayName: 'Flutter User',
    );

    setState(() {
      isSessionInitialized = success;
      isInitializing = false;
    });

    if (!success) {
      _showError('Failed to initialize PlayFab session. Please try again.');
    }
  }

  Future<void> _uploadProject() async {
    if (!_formKey.currentState!.validate()) return;
    if (!isSessionInitialized) {
      _showError('PlayFab session not initialized');
      return;
    }

    setState(() {
      isUploading = true;
    });

    try {
      String title = titleController.text.trim();
      String url = projectUrlController.text.trim();
      String imageUrl = uploadImageUrlController.text.trim();

      await uploadService.uploadProject(
        context: context,
        title: title,
        downloadUrl: url,
        imageUrls: imageUrl,
      );

      // Clear form and navigate back to dashboard
      _clearForm();
      Get.off(() => const Dashboard()); // You might want to change this to PlayFabDashboard
    } catch (e) {
      _showError('Failed to upload project: ${e.toString()}');
    } finally {
      setState(() {
        isUploading = false;
      });
    }
  }

  void _showError(String message) {
    Get.snackbar(
      'Error',
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.red,
      colorText: Colors.white,
      duration: const Duration(seconds: 3),
    );
  }

  void _clearForm() {
    titleController.clear();
    projectUrlController.clear();
    uploadImageUrlController.clear();
    _formKey.currentState?.reset();
    setState(() {}); // Trigger rebuild to hide image preview
  }

  String? _validateUrl(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return 'Please enter $fieldName';
    }

    // Basic URL validation
    final uri = Uri.tryParse(value);
    if (uri == null || (!uri.hasScheme || (!uri.scheme.startsWith('http')))) {
      return 'Please enter a valid URL (starting with http:// or https://)';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload New Project'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (!isInitializing && isSessionInitialized)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: _clearForm,
              tooltip: 'Clear Form',
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isInitializing) {
      return const Center(
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Initializing PlayFab session...'),
            ],
          ),
        ),
      );
    }

    if (!isSessionInitialized) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            const Text(
              'Failed to connect to PlayFab',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('Please check your internet connection and try again.'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  isInitializing = true;
                });
                _initializePlayFab();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [

            const SizedBox(height: 24),

            // Instructions
            const Text(
              'Fill in the details below to upload your project:',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 20),



            // Form fields
            _buildFormField(
              controller: titleController,
              label: 'Project Title',
              icon: Icons.title,
              hint: 'Enter a descriptive title for your project',
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter project title';
                }
                if (value.length < 3) {
                  return 'Title must be at least 3 characters';
                }
                if (value.length > 100) {
                  return 'Title must be less than 100 characters';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            _buildFormField(
              controller: projectUrlController,
              label: 'Project Download URL',
              icon: Icons.link,
              hint: 'https://example.com/your-project-file',
              validator: (value) => _validateUrl(value, 'project URL'),
            ),

            const SizedBox(height: 20),

            _buildFormField(
              controller: uploadImageUrlController,
              label: 'Project Image URL',
              icon: Icons.image,
              hint: 'https://example.com/your-image.jpg',
              validator: (value) => _validateUrl(value, 'image URL'),
            ),

            const SizedBox(height: 24),

            // Image preview section
            if (uploadImageUrlController.text.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Image Preview',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          uploadImageUrlController.text,
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Container(
                              height: 200,
                              color: Colors.grey[200],
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                height: 200,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.broken_image, size: 48),
                                      SizedBox(height: 8),
                                      Text('Invalid image URL'),
                                      Text(
                                        'Please check the URL and try again',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 20),

            // Upload button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isUploading ? null : _uploadProject,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: isUploading
                    ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text('Uploading...'),
                  ],
                )
                    : const Text(
                  'Upload Project',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Cancel button
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: isUploading
                    ? null
                    : () {
                  Get.back();
                },
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hint,
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: Colors.white.withOpacity(0.1),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        prefixIcon: Icon(icon),
        counterText: '',
      ),
      validator: validator,
      onChanged: (value) {
        // Trigger rebuild for image preview
        if (controller == uploadImageUrlController) {
          setState(() {});
        }
      },
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    projectUrlController.dispose();
    uploadImageUrlController.dispose();
    super.dispose();
  }
}