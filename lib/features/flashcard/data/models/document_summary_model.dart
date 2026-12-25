import 'package:equatable/equatable.dart';

/// A structured section inside a generated summary.
class SummarySection extends Equatable {
  final String heading;
  final String body;

  const SummarySection({required this.heading, required this.body});

  @override
  List<Object?> get props => [heading, body];
}

/// A summary generated from an uploaded academic document and saved
/// to the user's personal library.
class DocumentSummaryModel extends Equatable {
  final String id;
  final String userId;
  final String title;
  final String sourceFileName;
  final List<SummarySection> sections;
  final DateTime createdAt;

  const DocumentSummaryModel({
    required this.id,
    this.userId = '',
    required this.title,
    this.sourceFileName = '',
    required this.sections,
    required this.createdAt,
  });

  String get plainText => sections
      .map((s) => '## ${s.heading}\n\n${s.body}')
      .join('\n\n');

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'title': title,
        'sourceFileName': sourceFileName,
        'sections': sections
            .map((s) => {'heading': s.heading, 'body': s.body})
            .toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory DocumentSummaryModel.fromMap(Map<String, dynamic> map) {
    final rawSections = (map['sections'] as List?) ?? const [];
    return DocumentSummaryModel(
      id: map['id'] as String,
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      sourceFileName: map['sourceFileName'] as String? ?? '',
      sections: rawSections
          .map(
            (s) => SummarySection(
              heading: (s as Map)['heading'] as String? ?? '',
              body: s['body'] as String? ?? '',
            ),
          )
          .toList(),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  @override
  List<Object?> get props =>
      [id, userId, title, sourceFileName, sections, createdAt];
}
