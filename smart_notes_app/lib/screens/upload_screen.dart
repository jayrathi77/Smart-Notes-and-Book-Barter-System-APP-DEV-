import 'dart:io' as io;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/note.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';

class UploadScreen extends StatelessWidget {
  const UploadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Upload Content', style: TextStyle(fontWeight: FontWeight.w700)),
          bottom: const TabBar(
            indicatorSize: TabBarIndicatorSize.tab,
            indicatorWeight: 3,
            labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 16),
            tabs: [
              Tab(text: 'Notes / PYQs'),
              Tab(text: 'Books'),
            ],
          ),
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Theme.of(context).colorScheme.surface,
                Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              ],
            ),
          ),
          child: const TabBarView(
            children: [
              UploadNoteForm(),
              UploadBookForm(),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// MODERN INPUT DECORATION HELPER
// ---------------------------------------------------------------------------
InputDecoration _modernDecoration(BuildContext context, String label, {IconData? prefixIcon}) {
  return InputDecoration(
    labelText: label,
    alignLabelWithHint: true,
    filled: true,
    fillColor: Theme.of(context).colorScheme.surface,
    prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: Theme.of(context).colorScheme.primary) : null,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Theme.of(context).colorScheme.error, width: 1),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Theme.of(context).colorScheme.error, width: 2),
    ),
  );
}

// ---------------------------------------------------------------------------
// UPLOAD NOTE FORM
// ---------------------------------------------------------------------------
class UploadNoteForm extends StatefulWidget {
  const UploadNoteForm({super.key});

  @override
  State<UploadNoteForm> createState() => _UploadNoteFormState();
}

class _UploadNoteFormState extends State<UploadNoteForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  String _priceLabel = 'Free';
  String _type = 'Note';
  dynamic selectedFile;
  String? _selectedFileName;
  bool _isUploading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'docx'],
        withData: kIsWeb,
      );

      if (!mounted) return; // FIX: guard after await

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.single;
        setState(() {
          _selectedFileName = file.name;
          if (kIsWeb) {
            selectedFile = file.bytes;
          } else if (file.path != null) {
            selectedFile = io.File(file.path!);
          }
        });
        _snack('File selected: $_selectedFileName');
      }
    } catch (e) {
      if (mounted) _snack('Error picking file: $e');
    }
  }

  Future<void> _upload() async {
    if (_isUploading) return;

    if (!_formKey.currentState!.validate()) {
      _snack('Please fill all required fields correctly.');
      return;
    }

    if (selectedFile == null) {
      _snack('Please select a file before uploading.');
      return;
    }

    setState(() => _isUploading = true);

    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      final firestore = Provider.of<FirestoreService>(context, listen: false);
      final storage = StorageService();
      final user = auth.currentUser;
      final String uid = user?.id ?? 'demo_user_123';

      final owner = await firestore.getUser(uid);
      if (!mounted) return; // FIX: guard after await

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileExtension = _selectedFileName?.split('.').last.toLowerCase() ?? 'pdf';
      final storagePath = 'notes/$timestamp.$fileExtension';

      final fileUrl = await storage.uploadFile(storagePath, selectedFile);
      if (!mounted) return; // FIX: guard after await

      // Build price label safely before any more awaits
      final priceText = _priceLabel == 'Paid'
          ? 'Rs ${double.tryParse(_amountController.text.trim())?.toStringAsFixed(0) ?? '0'}'
          : 'Free';

      final note = Note(
        id: DateTime.now().toString(),
        title: _titleController.text.trim(),
        subject: _subjectController.text.trim(),
        description: _descriptionController.text.trim(),
        fileUrl: fileUrl,
        priceLabel: priceText,
        ownerId: uid,
        ownerName: owner?.name ?? 'Student',
        type: _type,
        createdAt: DateTime.now(),
      );

      await firestore.addNote(note);
      if (!mounted) return; // FIX: guard after await

      // FIX: Reset form AND loading state in ONE setState to avoid double-rebuild
      _titleController.clear();
      _subjectController.clear();
      _descriptionController.clear();
      _amountController.clear();
      setState(() {
        selectedFile = null;
        _selectedFileName = null;
        _isUploading = false; // clear loading here, not in finally
      });

      // FIX: Show dialog instead of easy-to-miss snackbar
      _showSuccessDialog('Note uploaded successfully!');
    } catch (e) {
      if (mounted) _snack('Upload failed: ${e.toString()}');
    } finally {
      // FIX: Only reset if still uploading (success path already cleared it)
      if (mounted && _isUploading) {
        setState(() => _isUploading = false);
      }
    }
  }

  // FIX: Always guard with mounted check
  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // FIX: Success dialog — can't be missed like a snackbar
  void _showSuccessDialog(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.green, size: 72),
            const SizedBox(height: 16),
            const Text(
              'Upload Successful!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              minimumSize: const Size(120, 44),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _titleController,
              decoration: _modernDecoration(context, 'Title', prefixIcon: Icons.title),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Title cannot be empty' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _subjectController,
              decoration: _modernDecoration(context, 'Subject', prefixIcon: Icons.book_outlined),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Subject cannot be empty' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: _modernDecoration(context, 'Description', prefixIcon: Icons.description_outlined),
              maxLines: 4,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Description is mandatory' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _type,
                    items: ['Note', 'PYQ'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setState(() => _type = v ?? 'Note'),
                    decoration: _modernDecoration(context, 'Type'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _priceLabel,
                    items: ['Free', 'Paid'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setState(() {
                      _priceLabel = v ?? 'Free';
                      if (_priceLabel == 'Free') _amountController.clear();
                    }),
                    decoration: _modernDecoration(context, 'Pricing'),
                  ),
                ),
              ],
            ),
            if (_priceLabel == 'Paid') ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: _modernDecoration(context, 'Enter Amount').copyWith(prefixText: 'Rs '),
                validator: (value) {
                  if (_priceLabel != 'Paid') return null;
                  final amount = double.tryParse((value ?? '').trim());
                  if (amount == null || amount <= 0) return 'Enter valid amount';
                  return null;
                },
              ),
            ],
            const SizedBox(height: 24),

            // Modern File Picker Button
            InkWell(
              onTap: _isUploading ? null : _pickFile,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.5),
                  border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5), width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(
                      _selectedFileName != null ? Icons.check_circle : Icons.upload_file_rounded,
                      size: 40,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _selectedFileName ?? 'Tap to pick PDF / Image',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Upload Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 4,
                ),
                onPressed: _isUploading ? null : _upload,
                child: _isUploading
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          ),
                          SizedBox(width: 12),
                          Text('Uploading...', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                        ],
                      )
                    : const Text('Upload Note', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// UPLOAD BOOK FORM
// ---------------------------------------------------------------------------
class UploadBookForm extends StatefulWidget {
  const UploadBookForm({super.key});

  @override
  State<UploadBookForm> createState() => _UploadBookFormState();
}

class _UploadBookFormState extends State<UploadBookForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _actualPriceController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  String _mode = 'Sell';
  String _condition = 'New';
  List<dynamic> _imageData = [];
  bool _isUploading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    _actualPriceController.dispose();
    _sellingPriceController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      if (kIsWeb) {
        final result = await FilePicker.pickFiles(
          type: FileType.image,
          allowMultiple: true,
          withData: true,
        );
        if (!mounted) return; // FIX: guard after await
        if (result != null && result.files.isNotEmpty) {
          final images = result.files.map((file) => file.bytes).whereType<Uint8List>().toList();
          if (images.isNotEmpty) {
            setState(() => _imageData = images);
            _snack('${images.length} images selected');
          }
        }
      } else {
        final picker = ImagePicker();
        final images = await picker.pickMultiImage(maxHeight: 1024, maxWidth: 1024, imageQuality: 85);
        if (!mounted) return; // FIX: guard after await
        if (images.isNotEmpty) {
          setState(() => _imageData = images.map((e) => io.File(e.path)).toList());
          _snack('${images.length} images selected');
        }
      }
    } catch (e) {
      if (mounted) _snack('Error picking images: $e');
    }
  }

  Future<void> _upload() async {
    if (_isUploading) return;

    if (!_formKey.currentState!.validate()) {
      _snack('Please fill all required fields correctly.');
      return;
    }

    if (_imageData.length < 1) {
      _snack('Please select at least 1 image (selected: ${_imageData.length})');
      return;
    }

    setState(() => _isUploading = true);

    try {
      final auth = Provider.of<AuthService>(context, listen: false);
      final firestore = Provider.of<FirestoreService>(context, listen: false);
      final user = auth.currentUser;
      final String uid = user?.id ?? 'demo_user_123';

      final owner = await firestore.getUser(uid);
      if (!mounted) return; // FIX: guard after await

      await firestore.uploadBookData(
        title: _titleController.text.trim(),
        author: _authorController.text.trim(),
        subject: _subjectController.text.trim(),
        description: _descriptionController.text.trim(),
        actualPrice: double.parse(_actualPriceController.text),
        sellingPrice: double.parse(_sellingPriceController.text),
        mode: _mode,
        condition: _condition,
        imageFiles: _imageData,
        ownerId: uid,
        ownerName: owner?.name ?? 'Student',
      );
      if (!mounted) return; // FIX: guard after await

      // FIX: Reset form AND loading in ONE setState
      _titleController.clear();
      _authorController.clear();
      _subjectController.clear();
      _descriptionController.clear();
      _actualPriceController.clear();
      _sellingPriceController.clear();
      setState(() {
        _imageData = [];
        _isUploading = false; // clear loading here, not in finally
      });

      // FIX: Show dialog instead of easy-to-miss snackbar
      _showSuccessDialog('Your book has been listed successfully!');
    } on ArgumentError catch (e) {
      if (mounted) _snack('Validation error: ${e.message}');
    } catch (e) {
      if (mounted) _snack('Upload failed: ${e.toString()}');
    } finally {
      // FIX: Only reset if still uploading (success path already cleared it)
      if (mounted && _isUploading) {
        setState(() => _isUploading = false);
      }
    }
  }

  // FIX: Always guard with mounted check
  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // FIX: Success dialog — can't be missed like a snackbar
  void _showSuccessDialog(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.green, size: 72),
            const SizedBox(height: 16),
            const Text(
              'Upload Successful!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              minimumSize: const Size(120, 44),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _titleController,
              decoration: _modernDecoration(context, 'Title', prefixIcon: Icons.title),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Title cannot be empty' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _authorController,
              decoration: _modernDecoration(context, 'Author', prefixIcon: Icons.person_outline),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Author cannot be empty' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _subjectController,
              decoration: _modernDecoration(context, 'Subject', prefixIcon: Icons.menu_book),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Subject cannot be empty' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              maxLines: 4,
              decoration: _modernDecoration(context, 'Description', prefixIcon: Icons.description_outlined),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Description required' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _actualPriceController,
                    decoration: _modernDecoration(context, 'Actual Price').copyWith(prefixText: 'Rs '),
                    keyboardType: TextInputType.number,
                    validator: (v) => (double.tryParse(v ?? '') == null) ? 'Invalid' : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _sellingPriceController,
                    decoration: _modernDecoration(context, 'Selling Price').copyWith(prefixText: 'Rs '),
                    keyboardType: TextInputType.number,
                    validator: (v) => (double.tryParse(v ?? '') == null) ? 'Invalid' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _mode,
                    items: ['Sell', 'Donate', 'Exchange', 'Borrow'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setState(() => _mode = v ?? 'Sell'),
                    decoration: _modernDecoration(context, 'Mode'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _condition,
                    items: ['New', 'Like New', 'Used'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setState(() => _condition = v ?? 'Used'),
                    decoration: _modernDecoration(context, 'Condition'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Image Picker Section
            InkWell(
              onTap: _isUploading ? null : _pickImages,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondaryContainer.withValues(alpha: 0.5),
                  border: Border.all(color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.5), width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(
                      _imageData.isNotEmpty ? Icons.collections : Icons.add_photo_alternate_rounded,
                      size: 40,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _imageData.isNotEmpty ? '${_imageData.length} Images Selected' : 'Tap to pick Images (Min 1)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_imageData.isNotEmpty) ...[
              const SizedBox(height: 16),
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _imageData.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final data = _imageData[i];
                    return Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4, offset: const Offset(0, 2))
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: kIsWeb
                            ? Image.memory(data as Uint8List, fit: BoxFit.cover)
                            : Image.file(data as io.File, fit: BoxFit.cover),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 4,
                ),
                onPressed: _isUploading ? null : _upload,
                child: _isUploading
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          ),
                          SizedBox(width: 12),
                          Text('Uploading...', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                        ],
                      )
                    : const Text('Upload Book', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}