class AssignmentModel {
  final String id;
  final String? title;
  final String assignmentType;
  final String? universityName;
  final String? degreeName;
  final String? majorName;
  final Map<String, dynamic>? contextInputs;
  final List<Map<String, dynamic>>? documentSections;
  final String? fullContentMarkdown;
  final List<Map<String, dynamic>>? chatHistory;
  final String status;
  final String? errorMessage;
  final int? wordCountCurrent;
  final int? wordCountTarget;
  final int generationCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  static const typeEssay = 'essay';
  static const typeResearchPaper = 'research_paper';
  static const typeLabReport = 'lab_report';
  static const typeCaseStudy = 'case_study';
  static const typePresentationScript = 'presentation_script';

  const AssignmentModel({
    required this.id,
    this.title,
    required this.assignmentType,
    this.universityName,
    this.degreeName,
    this.majorName,
    this.contextInputs,
    this.documentSections,
    this.fullContentMarkdown,
    this.chatHistory,
    required this.status,
    this.errorMessage,
    this.wordCountCurrent,
    this.wordCountTarget,
    this.generationCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  bool get isGenerating => status == 'generating';
  bool get isGenerated => status == 'generated';
  bool get hasError => status == 'error';

  String get typeLabel {
    switch (assignmentType) {
      case typeEssay:
        return 'Essay';
      case typeResearchPaper:
        return 'Research Paper';
      case typeLabReport:
        return 'Lab Report';
      case typeCaseStudy:
        return 'Case Study';
      case typePresentationScript:
        return 'Presentation Script';
      default:
        return assignmentType;
    }
  }

  factory AssignmentModel.fromJson(Map<String, dynamic> json) {
    return AssignmentModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      title: json['title'],
      assignmentType: json['assignmentType'] ?? typeEssay,
      universityName: json['universityName'],
      degreeName: json['degreeName'],
      majorName: json['majorName'],
      contextInputs: json['contextInputs'] is Map
          ? Map<String, dynamic>.from(json['contextInputs'])
          : null,
      documentSections: (json['documentSections'] as List<dynamic>?)
          ?.map((s) => Map<String, dynamic>.from(s))
          .toList(),
      fullContentMarkdown: json['fullContentMarkdown'],
      chatHistory: (json['chatHistory'] as List<dynamic>?)
          ?.map((c) => Map<String, dynamic>.from(c))
          .toList(),
      status: json['status'] ?? 'draft',
      errorMessage: json['errorMessage'],
      wordCountCurrent: json['wordCountCurrent'],
      wordCountTarget: json['wordCountTarget'],
      generationCount: json['generationCount'] ?? 0,
      createdAt: json['createdAt'] != null ? DateTime.tryParse('${json['createdAt']}Z')?.toLocal() : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse('${json['updatedAt']}Z')?.toLocal() : null,
    );
  }

  Map<String, dynamic> toCreateJson() => {
        'assignmentType': assignmentType,
        if (title != null) 'title': title,
        if (universityName != null) 'universityName': universityName,
        if (degreeName != null) 'degreeName': degreeName,
        if (majorName != null) 'majorName': majorName,
        if (contextInputs != null) 'contextInputs': contextInputs,
      };
}
