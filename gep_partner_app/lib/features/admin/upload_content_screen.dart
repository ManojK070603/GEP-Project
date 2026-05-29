import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../services/content_service.dart';
import '../../services/cloudinary_service.dart';
import '../../services/uploaded_content_store.dart';

class UploadContentScreen extends StatefulWidget {
  const UploadContentScreen({super.key});

  @override
  State<UploadContentScreen> createState() => _UploadContentScreenState();
}

class _UploadContentScreenState extends State<UploadContentScreen> {
  File? selectedFile;
  String title = "";
  String type = "video";
  String category = "learning";
  bool isUploading = false;

  Future<void> pickFile() async {
    final result = await FilePicker.platform.pickFiles();

    if (result != null) {
      selectedFile = File(result.files.single.path!);
      setState(() {});
    }
  }

  Future<void> upload() async {
    if (selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a file")),
      );
      return;
    }

    setState(() => isUploading = true);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Uploading...")),
    );

    try {
      String? fileUrl = await CloudinaryService.uploadFile(selectedFile!);

      if (fileUrl != null) {
        debugPrint("Uploaded URL: $fileUrl");
        debugPrint("Category: $category");

        UploadedContentStore.addContent(category, fileUrl);
        
        // Optional: Update our backend with the Cloudinary URL
        try {
          await ContentService().uploadContent(
            file: selectedFile!,
            title: title,
            type: type,
          );
        } catch (e) {
          debugPrint("Backend upload error (ignored): $e");
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Upload Successful 🚀")),
          );
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Upload failed")),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Upload failed: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Upload Content")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: "Title",
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => title = v,
            ),
            const SizedBox(height: 16),
            const Text("Category:", style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              value: category,
              isExpanded: true,
              items: const [
                DropdownMenuItem(value: "learning", child: Text("My Learning")),
                DropdownMenuItem(value: "marketing", child: Text("Marketing")),
                DropdownMenuItem(value: "offers", child: Text("Offers")),
              ],
              onChanged: (v) {
                setState(() {
                  category = v!;
                });
              },
            ),
            const SizedBox(height: 16),
            const Text("Content Type:", style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              value: type,
              isExpanded: true,
              items: const [
                DropdownMenuItem(value: "video", child: Text("Video")),
                DropdownMenuItem(value: "pdf", child: Text("PDF")),
                DropdownMenuItem(value: "image", child: Text("Image")),
              ],
              onChanged: (v) => setState(() => type = v!),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: pickFile,
              icon: const Icon(Icons.attach_file),
              label: Text(selectedFile == null ? "Pick File" : "Change File"),
            ),
            if (selectedFile != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  "Selected: ${selectedFile!.path.split(Platform.pathSeparator).last}",
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            const Spacer(),
            ElevatedButton(
              onPressed: isUploading ? null : upload,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: isUploading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Upload Content"),
            ),
          ],
        ),
      ),
    );
  }
}
