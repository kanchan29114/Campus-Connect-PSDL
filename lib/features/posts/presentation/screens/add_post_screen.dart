import 'dart:io';
import 'package:campus_connect/providers/auth_provider.dart';
import 'package:campus_connect/models/post_model.dart';
import 'package:campus_connect/providers/post_provider.dart';
import 'package:campus_connect/services/image_upload_service.dart';
import 'package:campus_connect/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';

class AddPostScreen extends ConsumerStatefulWidget {
  final Post? postToEdit;
  const AddPostScreen({super.key, this.postToEdit});

  @override
  ConsumerState<AddPostScreen> createState() => _AddPostScreenState();
}

class _AddPostScreenState extends ConsumerState<AddPostScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  final _imageService = ImageUploadService();

  String _selectedCategory = PostCategory.announcements;
  bool _isLoading = false;
  List<File> _selectedImages = [];
  bool _isAnonymous = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.postToEdit?.title);
    _descriptionController = TextEditingController(text: widget.postToEdit?.description);
    if (widget.postToEdit != null) {
      _selectedCategory = widget.postToEdit!.category;
      _isAnonymous = widget.postToEdit!.isAnonymous;
      _tagsController.text = widget.postToEdit!.tags.join(', ');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    if (source == ImageSource.gallery) {
      final images = await _imageService.pickMultiImages();
      if (images.isNotEmpty) {
        setState(() => _selectedImages = images);
      }
    } else {
      final image = await _imageService.pickImageFromCamera();
      if (image != null) {
        setState(() => _selectedImages = [image]);
      }
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Wrap(
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
                  title: const Text('Choose up to 3 from gallery'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
                  title: const Text('Take a photo'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  final _tagsController = TextEditingController();

  Future<void> _submitPost() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a title')));
      return;
    }
    if (_descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a description')));
      return;
    }

    final currentUser = ref.read(authStateProvider).value;
    if (currentUser == null) return;

    setState(() => _isLoading = true);

    try {
      List<String> finalImageUrls = widget.postToEdit?.imageUrls ?? [];
      
      // Upload new images
      if (_selectedImages.isNotEmpty) {
        if (widget.postToEdit == null) finalImageUrls = []; // Clear if new post? or maybe keep old? 
        // User behavior for edit: usually you either keep old or replace. 
        // But for "New Post", we start with empty.
        
        for (var imageFile in _selectedImages) {
          final newUrl = await _imageService.uploadPostImage(imageFile, currentUser.uid);
          if (newUrl != null) finalImageUrls.add(newUrl);
        }
      }

      final tags = _tagsController.text.split(',').map((e) => e.trim().replaceAll('#', '')).where((e) => e.isNotEmpty).toList();

      if (widget.postToEdit != null) {
        final updatedPost = widget.postToEdit!.copyWith(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          category: _selectedCategory,
          imageUrls: finalImageUrls,
          isAnonymous: _isAnonymous,
          tags: tags,
        );
        await ref.read(firestoreServiceProvider).updatePost(updatedPost);
      } else {
        await ref.read(firestoreServiceProvider).addPost(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          category: _selectedCategory,
          authorId: currentUser.uid,
          authorName: currentUser.displayName ?? 'Anonymous',
          authorPhotoUrl: currentUser.photoURL,
          imageUrls: finalImageUrls,
          isAnonymous: _isAnonymous,
          tags: tags,
        );
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.postToEdit != null ? 'Buzz updated!' : 'Buzz created!'), backgroundColor: AppColors.success),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.postToEdit != null ? 'Edit Buzz' : 'New Buzz', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category Selection
              const Text('What is this about?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white70)),
              const SizedBox(height: 12),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: PostCategory.all.map((cat) {
                    final isSelected = _selectedCategory == cat;
                    final color = PostCategory.getColor(cat);
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: isSelected,
                        onSelected: (val) => setState(() => _selectedCategory = cat),
                        selectedColor: color.withOpacity(0.2),
                        backgroundColor: Colors.transparent,
                        labelStyle: TextStyle(
                          color: isSelected ? color : Colors.white60,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: isSelected ? color : Colors.white12),
                        ),
                        showCheckmark: false,
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 24),

              // Settings Card (Anonymous)
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: SwitchListTile(
                  title: const Text('Post Anonymously', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text('Your identity will be hidden', style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12)),
                  secondary: Icon(Icons.visibility_off, color: _isAnonymous ? AppColors.primary : Colors.white24),
                  value: _isAnonymous,
                  onChanged: (val) => setState(() => _isAnonymous = val),
                  activeColor: AppColors.primary,
                ),
              ),
              const SizedBox(height: 24),

              // Inputs Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _titleController,
                      style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: "Give it a title...",
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        fillColor: Colors.transparent,
                        counterText: "",
                      ),
                      maxLength: 100,
                    ),
                    const Divider(color: Colors.white10),
                    TextFormField(
                      controller: _descriptionController,
                      style: const TextStyle(fontSize: 16, color: Colors.white, height: 1.5),
                      maxLines: 6,
                      decoration: const InputDecoration(
                        hintText: "Share details, advice, or a question...",
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        fillColor: Colors.transparent,
                      ),
                    ),
                    const Divider(color: Colors.white10),
                    TextFormField(
                      controller: _tagsController,
                      style: const TextStyle(fontSize: 14, color: AppColors.primary),
                      decoration: const InputDecoration(
                        hintText: "Add tags (e.g. notes, jobs, help)",
                        prefixText: "# ",
                        prefixStyle: TextStyle(color: AppColors.primary),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        fillColor: Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Existing Images (if any)
              if (widget.postToEdit != null && widget.postToEdit!.imageUrls.isNotEmpty) ...[
                const Text('Current Images', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white60)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: widget.postToEdit!.imageUrls.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(widget.postToEdit!.imageUrls[index], width: 100, fit: BoxFit.cover),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Add New Image Card
              GestureDetector(
                onTap: _isLoading ? null : _showImageSourceDialog,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: _selectedImages.isNotEmpty
                      ? Column(
                          children: [
                            SizedBox(
                              height: 200,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: _selectedImages.length,
                                itemBuilder: (context, index) {
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(16),
                                          child: Image.file(_selectedImages[index], width: 200, height: 200, fit: BoxFit.cover),
                                        ),
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: CircleAvatar(
                                            radius: 14,
                                            backgroundColor: Colors.black54,
                                            child: IconButton(
                                              padding: EdgeInsets.zero,
                                              onPressed: () => setState(() => _selectedImages.removeAt(index)),
                                              icon: const Icon(Icons.close_rounded, color: Colors.white, size: 16),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text('Tap to change or add photos', style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 12)),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined, color: Colors.white.withOpacity(0.2), size: 32),
                            const SizedBox(height: 8),
                            Text(
                              'Add Photos (2-3 max)',
                              style: TextStyle(color: Colors.white.withOpacity(0.2), fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 48),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitPost,
                  child: _isLoading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(widget.postToEdit != null ? 'Update Buzz' : 'Post to Campus'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
