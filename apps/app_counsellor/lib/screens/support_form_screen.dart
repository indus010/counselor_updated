import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:common/api/api_client.dart';

// Web-only import for file picker (allowed in web build)
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

class SupportFormScreen extends StatefulWidget {
  const SupportFormScreen({super.key});

  @override
  State<SupportFormScreen> createState() => _SupportFormScreenState();
}

class _SupportFormScreenState extends State<SupportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  bool _submitting = false;

  // Web-only attachment
  Uint8List? _attachmentBytes;
  String? _attachmentFilename;

  final ApiClient _api = ApiClient();

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFileWeb() async {
    // Use a hidden input element to pick files on web
    final input = html.FileUploadInputElement();
    // Only allow JPG, PNG and PDF uploads
    input.accept = 'image/jpeg,image/png,application/pdf';
    input.multiple = false;
    input.click();
    await input.onChange.first;
    final files = input.files;
    if (files == null || files.isEmpty) return;
    final file = files.first;
    // Only allow JPG, PNG, PDF
    final allowedTypes = ['image/jpeg', 'image/png', 'application/pdf'];
    final lowerName = file.name.toLowerCase();
    final allowedExts = ['.jpg', '.jpeg', '.png', '.pdf'];
    final fileType = file.type;
    final isAllowed = allowedTypes.contains(fileType) ||
        allowedExts.any((ext) => lowerName.endsWith(ext));
    if (!isAllowed) {
      // Inform user and abort selection
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Only JPG, PNG and PDF attachments are allowed')),
      );
      return;
    }
    // Set filename immediately so UI shows selection even if read fails
    setState(() {
      final size = file.size;
      _attachmentFilename = '${file.name} (${size} bytes)';
    });

    // Read file bytes; handle different result types defensively
    try {
      final reader = html.FileReader();
      reader.readAsArrayBuffer(file);
      await reader.onLoad.first;
      final arrayBuffer = reader.result;
      if (arrayBuffer is ByteBuffer) {
        final bytes = arrayBuffer.asUint8List();
        setState(() => _attachmentBytes = bytes);
      } else if (arrayBuffer is List<int>) {
        // Sometimes interop returns a plain List<int>
        setState(() => _attachmentBytes = Uint8List.fromList(arrayBuffer));
      } else if (arrayBuffer != null) {
        // Fallback: attempt to convert via `toString()` (not ideal)
        try {
          final str = arrayBuffer.toString();
          setState(() => _attachmentBytes = Uint8List.fromList(str.codeUnits));
        } catch (_) {
          // ignore - leave bytes null but filename is shown
        }
      }
    } catch (e) {
      // reading failed; we still show filename so user knows a file was chosen
      debugPrint('Failed to read picked file: $e');
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final title = _titleController.text.trim();
      final desc = _descriptionController.text.trim();

      final result = await _api.createSupportTicket(
        title: title,
        description: desc,
        attachmentBytes: _attachmentBytes,
        attachmentFilename: _attachmentFilename,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Support ticket submitted')),
      );
      Navigator.pop(context, result);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Support')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Problem title'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration:
                    const InputDecoration(labelText: 'Problem description'),
                minLines: 4,
                maxLines: 8,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter a description'
                    : null,
              ),
              const SizedBox(height: 12),
              if (kIsWeb) ...[
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _pickFileWeb,
                      icon: const Icon(Icons.attach_file),
                      label: const Text('Choose attachment'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(_attachmentFilename ?? 'No file chosen'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ] else ...[
                Text('Attachment upload is currently supported on web only.'),
                const SizedBox(height: 12),
              ],
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Submit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
