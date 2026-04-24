import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'models/article_model.dart';
import 'article_detail_screen.dart';
import '../auth/services/auth_service.dart';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:typed_data';

class ArticlesScreen extends StatefulWidget {
  const ArticlesScreen({super.key});

  @override
  State<ArticlesScreen> createState() => _ArticlesScreenState();
}

class _ArticlesScreenState extends State<ArticlesScreen> {
  final AuthService _authService = AuthService();

  void _showAddArticleSheet(BuildContext context) {
    bool isSubmitting = false;
    final titleCtrl = TextEditingController();
    final summaryCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    
    // File state
    PlatformFile? selectedFile;
    Uint8List? fileBytes;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            
            Future<void> pickFile() async {
              FilePickerResult? result = await FilePicker.platform.pickFiles(
                type: FileType.custom,
                allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
                withData: true, // Crucial for Flutter Web
              );

              if (result != null) {
                setState(() {
                  selectedFile = result.files.first;
                  fileBytes = result.files.first.bytes;
                });
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Share an Article or Document',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: titleCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Title',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: summaryCtrl,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Short Summary',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: contentCtrl,
                      enabled: !isSubmitting,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Full Content',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // File Picker Button
                    OutlinedButton.icon(
                      onPressed: isSubmitting ? null : pickFile,
                      icon: Icon(selectedFile != null ? Icons.check_circle : Icons.upload_file),
                      label: Text(
                        selectedFile != null 
                            ? 'Attached: ${selectedFile!.name}' 
                            : 'Upload PDF or Image (Optional)',
                        style: TextStyle(
                          color: selectedFile != null ? Colors.green : null,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(
                          color: selectedFile != null 
                              ? Colors.green 
                              : Theme.of(context).dividerColor,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              final title = titleCtrl.text.trim();
                              final summary = summaryCtrl.text.trim();
                              final content = contentCtrl.text.trim();

                              if (title.isNotEmpty && (content.isNotEmpty || selectedFile != null)) {
                                setState(() => isSubmitting = true);
                                try {
                                  final uid = _authService.currentUser?.uid;
                                  if (uid == null) throw Exception("Not logged in");

                                  // Upload file to Firebase Storage if selected
                                  String? uploadedUrl;
                                  bool isPdf = false;
                                  
                                  if (selectedFile != null && fileBytes != null) {
                                    isPdf = selectedFile!.extension?.toLowerCase() == 'pdf';
                                    
                                    // Generate a unique filename using timestamp
                                    final fileName = '${DateTime.now().millisecondsSinceEpoch}_${selectedFile!.name}';
                                    final storageRef = FirebaseStorage.instance
                                        .ref()
                                        .child('materials')
                                        .child(uid)
                                        .child(fileName);
                                        
                                    // Upload bytes (works on Web)
                                    final uploadTask = await storageRef.putData(fileBytes!);
                                    uploadedUrl = await uploadTask.ref.getDownloadURL();
                                  }

                                  // Fetch user's name
                                  final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
                                  final authorName = userDoc.data()?['name'] ?? 'Unknown';

                                  await FirebaseFirestore.instance.collection('articles').add({
                                    'title': title,
                                    'summary': summary.isEmpty && content.isNotEmpty 
                                        ? content.substring(0, content.length > 50 ? 50 : content.length) 
                                        : summary,
                                    'content': content,
                                    'authorName': authorName,
                                    'authorId': uid,
                                    'createdAt': FieldValue.serverTimestamp(),
                                    'readTimeMinutes': content.isNotEmpty ? (content.split(' ').length / 200).ceil().clamp(1, 60) : 1,
                                    'imageUrl': isPdf ? null : uploadedUrl, 
                                    'pdfUrl': isPdf ? uploadedUrl : null,
                                  });

                                  if (context.mounted) Navigator.pop(context);
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Error: $e')),
                                    );
                                  }
                                } finally {
                                  if (context.mounted) setState(() => isSubmitting = false);
                                }
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Please add a title and some content or a file.')),
                                );
                              }
                            },
                      child: isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Publish', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Learning Materials'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddArticleSheet(context),
        backgroundColor: Theme.of(context).primaryColor,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('articles')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'No articles found yet.\nBe the first to share knowledge!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            );
          }

          final articles = snapshot.data!.docs.map((doc) => ArticleModel.fromDocument(doc)).toList();

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: articles.length,
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final article = articles[index];
              return Card(
                elevation: 2,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ArticleDetailScreen(article: article),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          article.title,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          article.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'By ${article.authorName}',
                              style: TextStyle(fontSize: 12, color: Theme.of(context).primaryColor),
                            ),
                            Row(
                              children: [
                                if (article.pdfUrl != null) ...[
                                  Icon(Icons.picture_as_pdf, size: 16, color: Colors.redAccent.shade100),
                                  const SizedBox(width: 8),
                                ],
                                Text(
                                  DateFormat.yMMMd().format(article.createdAt),
                                  style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.5)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
