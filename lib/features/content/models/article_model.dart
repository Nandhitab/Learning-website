import 'package:cloud_firestore/cloud_firestore.dart';

class ArticleModel {
  final String id;
  final String title;
  final String summary;
  final String content;
  final String authorName;
  final String? pdfUrl; // Optional PDF attachment URL
  final DateTime createdAt;

  ArticleModel({
    required this.id,
    required this.title,
    required this.summary,
    required this.content,
    required this.authorName,
    this.pdfUrl,
    required this.createdAt,
  });

  factory ArticleModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ArticleModel(
      id: doc.id,
      title: data['title'] ?? '',
      summary: data['summary'] ?? '',
      content: data['content'] ?? '',
      authorName: data['authorName'] ?? 'Unknown Author',
      pdfUrl: data['pdfUrl'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
