
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  bool uploading = false;

  final CollectionReference<Map<String, dynamic>> documents =
      FirebaseFirestore.instance.collection('documents');

  // SHOW MESSAGE
  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF252525),
      ),
    );
  }

  // UPLOAD FILE
  Future<void> uploadFile() async {
    if (uploading) return;

    try {
      // FILE PICKER 13.4.1 API
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      // USER CANCELLED
      if (file == null) return;

      if (!mounted) return;

      setState(() {
        uploading = true;
      });

      // READ FILE BYTES
      final fileBytes = await file.readAsBytes();

      if (fileBytes.isEmpty) {
        throw Exception('Selected file is empty.');
      }

      // CREATE UNIQUE FILE NAME
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.name}';

      // FIREBASE STORAGE REFERENCE
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('hospital_documents/$fileName');

      // UPLOAD FILE
      await storageRef.putData(
        fileBytes,
        SettableMetadata(
          contentType: getContentType(file.extension),
        ),
      );

      // GET DOWNLOAD URL
      final downloadUrl = await storageRef.getDownloadURL();

      // SAVE FILE DETAILS IN FIRESTORE
      await documents.add({
        'name': file.name,
        'url': downloadUrl,
        'storagePath': storageRef.fullPath,
        'type': file.extension?.toLowerCase() ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });

      showMessage('File uploaded successfully!');
    } on PlatformException catch (e) {
      showMessage(
        'File Picker Error: ${e.message ?? e.code}',
      );
    } on FirebaseException catch (e) {
      showMessage(
        'Firebase Error: ${e.message ?? e.code}',
      );
    } catch (e) {
      showMessage('Upload failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          uploading = false;
        });
      }
    }
  }

  // FILE CONTENT TYPE
  String getContentType(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';

      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';

      case 'png':
        return 'image/png';

      default:
        return 'application/octet-stream';
    }
  }

  // OPEN PDF
  Future<void> openPdf(String url) async {
    final uri = Uri.tryParse(url);

    if (uri == null || !uri.hasScheme) {
      showMessage('Invalid PDF link.');
      return;
    }

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        showMessage('Could not open PDF.');
      }
    } catch (e) {
      showMessage('Unable to open PDF: $e');
    }
  }

  // DELETE FILE
  Future<void> deleteFile(
    String id,
    String storagePath,
  ) async {
    try {
      // DELETE FROM STORAGE
      if (storagePath.isNotEmpty) {
        await FirebaseStorage.instance
            .ref()
            .child(storagePath)
            .delete();
      }

      // DELETE FROM FIRESTORE
      await documents.doc(id).delete();

      showMessage('File deleted successfully!');
    } on FirebaseException catch (e) {
      showMessage(
        'Delete Error: ${e.message ?? e.code}',
      );
    } catch (e) {
      showMessage('Delete failed: $e');
    }
  }

  // DELETE CONFIRMATION
  Future<void> confirmDelete(
    String id,
    String storagePath,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF181818),
          title: const Text(
            'Delete File',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'Are you sure you want to delete this file?',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        );
      },
    );

    if (result == true && mounted) {
      await deleteFile(id, storagePath);
    }
  }

  // IMAGE PREVIEW
  void previewImage(String url, String name) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xFF181818),
          child: SizedBox(
            height: 450,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Expanded(
                  child: InteractiveViewer(
                    child: Image.network(
                      url,
                      fit: BoxFit.contain,
                      loadingBuilder: (
                        context,
                        child,
                        progress,
                      ) {
                        if (progress == null) return child;

                        return const Center(
                          child: CircularProgressIndicator(
                            color: Colors.blueAccent,
                          ),
                        );
                      },
                      errorBuilder: (
                        context,
                        error,
                        stackTrace,
                      ) {
                        return const Center(
                          child: Text(
                            'Unable to load image',
                            style: TextStyle(color: Colors.white),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // DOCUMENT CARD
  Widget documentCard(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final type =
        (data['type'] ?? '').toString().toLowerCase();

    final url = (data['url'] ?? '').toString();

    final storagePath =
        (data['storagePath'] ?? '').toString();

    final name = (data['name'] ?? 'File').toString();

    final isPdf = type == 'pdf';

    final isImage =
        ['jpg', 'jpeg', 'png'].contains(type);

    return Card(
      color: const Color(0xFF181818),
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            // FILE ICON OR IMAGE
            SizedBox(
              width: 60,
              height: 60,
              child: isPdf
                  ? const Icon(
                      Icons.picture_as_pdf,
                      color: Colors.redAccent,
                      size: 40,
                    )
                  : isImage
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            url,
                            fit: BoxFit.cover,
                            errorBuilder: (
                              context,
                              error,
                              stackTrace,
                            ) {
                              return const Icon(
                                Icons.image,
                                color: Colors.blueAccent,
                                size: 40,
                              );
                            },
                          ),
                        )
                      : const Icon(
                          Icons.insert_drive_file,
                          color: Colors.blueAccent,
                          size: 40,
                        ),
            ),

            const SizedBox(width: 12),

            // FILE DETAILS
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    isPdf
                        ? 'PDF Document'
                        : isImage
                            ? 'Image'
                            : 'Document',
                    style: const TextStyle(
                      color: Colors.white70,
                    ),
                  ),

                  const SizedBox(height: 5),

                  TextButton(
                    onPressed: url.isEmpty
                        ? null
                        : () {
                            if (isPdf) {
                              openPdf(url);
                            } else if (isImage) {
                              previewImage(url, name);
                            } else {
                              openPdf(url);
                            }
                          },
                    child: Text(
                      isPdf ? 'Open PDF' : 'View File',
                      style: const TextStyle(
                        color: Colors.blueAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // DELETE BUTTON
            IconButton(
              tooltip: 'Delete',
              onPressed: () {
                confirmDelete(doc.id, storagePath);
              },
              icon: const Icon(
                Icons.delete_outline,
                color: Colors.redAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080808),

      appBar: AppBar(
        title: const Text('Documents & Images'),
        backgroundColor: const Color(0xFF080808),
        foregroundColor: Colors.white,
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // UPLOAD CARD
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white12,
              ),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.cloud_upload_outlined,
                  size: 65,
                  color: Colors.blueAccent,
                ),

                const SizedBox(height: 15),

                const Text(
                  'Upload Documents & Photos',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'PDF, JPG, JPEG and PNG supported',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: uploading ? null : uploadFile,
                    icon: const Icon(Icons.upload_file),
                    label: const Text(
                      'Select PDF / Image / Photo',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),

                if (uploading) ...[
                  const SizedBox(height: 20),

                  const CircularProgressIndicator(
                    color: Colors.blueAccent,
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Uploading file...',
                    style: TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 30),

          // UPLOADED FILES HEADING
          const Text(
            'Uploaded Files',
            style: TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          // FIRESTORE FILE LIST
          StreamBuilder<
              QuerySnapshot<Map<String, dynamic>>>(
            stream: documents
                .orderBy(
                  'createdAt',
                  descending: true,
                )
                .snapshots(),

            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Error: ${snapshot.error}',
                  style: const TextStyle(
                    color: Colors.red,
                  ),
                );
              }

              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: Colors.redAccent,
                  ),
                );
              }

              final files = snapshot.data?.docs ?? [];

              if (files.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(25),
                    child: Text(
                      'No files uploaded yet',
                      style: TextStyle(
                        color: Colors.white70,
                      ),
                    ),
                  ),
                );
              }

              return Column(
                children: files.map(documentCard).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
