import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:learnue4/services/api/upload_project_services.dart';


class UpdateProjects extends StatefulWidget {
  const UpdateProjects({super.key, required this.projectId});

  final String projectId;

  @override
  State<UpdateProjects> createState() => _UpdateProjectsState();
}

class _UpdateProjectsState extends State<UpdateProjects> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController titleController = TextEditingController();
  final TextEditingController projectUrlController = TextEditingController();
  final TextEditingController uploadImageUrlController = TextEditingController();

  final PlayFabUploadService uploadService = PlayFabUploadService();

  bool isLoading = true;
  bool isUpdating = false;
  bool isSessionInitialized = false;
  Map<String, dynamic>? projectData;

  @override
  void initState() {
    super.initState();
    _initializeAndLoadProject();
  }

  Future<void> _initializeAndLoadProject() async {
    // Initialize PlayFab session if not already done
    if (!uploadService.isSessionActive) {
      final customId = 'user_${DateTime.now().millisecondsSinceEpoch}';
      final success = await uploadService.initializeSession(
        customId: customId,
        displayName: 'Flutter User',
      );

      if (!success) {
        _showError('Failed to initialize PlayFab session');
        setState(() {
          isLoading = false;
        });
        return;
      }

      setState(() {
        isSessionInitialized = true;
      });
    } else {
      setState(() {
        isSessionInitialized = true;
      });
    }
  }

  Future<void> _updateProject() async {
    // if (!_formKey.currentState!.validate()) return;
    // if (!isSessionInitialized) {
    //   _showError('PlayFab session not initialized');
    //   return;
    // }
    //
    // setState(() {
    //   isUpdating = true;
    // });
    //
    // try {
    //   await uploadService.updateProject(
    //     context: context,
    //     projectKey: widget.projectId, // Changed from projectId to projectKey
    //     title: titleController.text.trim(),
    //     downloadUrl: projectUrlController.text.trim(),
    //     imageUrls: uploadImageUrlController.text.trim(),
    //   );
    //
    //   // Navigate back to dashboard after successful update
    //   Get.back();
    // } catch (e) {
    //   _showError('Failed to update project: ${e.toString()}');
    // } finally {
    //   setState(() {
    //     isUpdating = false;
    //   });
    // }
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
        title: const Text('Update Project'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (!isLoading && isSessionInitialized)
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
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading project details...'),
          ],
        ),
      );
    }

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Project info header
            if (projectData != null)
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Editing Project',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Project ID: ${widget.projectId}'),
                      if (projectData!['createdAt'] != null)
                        Text(
                          'Created: ${_formatDate(projectData!['createdAt'])}',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 20),

            // Form fields
            _buildFormField(
              controller: titleController,
              label: 'Project Title',
              icon: Icons.title,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter project title';
                }
                if (value.length < 3) {
                  return 'Title must be at least 3 characters';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            _buildFormField(
              controller: projectUrlController,
              label: 'Project Download URL',
              icon: Icons.link,
              validator: (value) => _validateUrl(value, 'project URL'),
            ),

            const SizedBox(height: 20),

            _buildFormField(
              controller: uploadImageUrlController,
              label: 'Image URL',
              icon: Icons.image,
              validator: (value) => _validateUrl(value, 'image URL'),
            ),

            const SizedBox(height: 30),

            // Preview section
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
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          uploadImageUrlController.text,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                height: 150,
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.broken_image, size: 48),
                                      Text('Invalid image URL'),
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

            const SizedBox(height: 30),

            // Update button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isUpdating ? null : _updateProject,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: isUpdating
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
                    Text('Updating...'),
                  ],
                )
                    : const Text(
                  'Update Project',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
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
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.grey[50],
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

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Unknown';
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    projectUrlController.dispose();
    uploadImageUrlController.dispose();
    super.dispose();
  }
}