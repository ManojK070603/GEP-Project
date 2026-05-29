class ContentModel {
  final String id;
  final String title;
  final String type; // video/pdf/image
  final String fileUrl;

  ContentModel({
    required this.id,
    required this.title,
    required this.type,
    required this.fileUrl,
  });

  factory ContentModel.fromJson(Map<String, dynamic> json) {
    return ContentModel(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      type: json['type'] ?? '',
      fileUrl: json['file_url'] ?? '',
    );
  }
}
