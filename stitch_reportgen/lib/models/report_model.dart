class ReportModel {
  final String id;
  final String? projectTitle;
  final String? internshipTitle;
  final String status;
  final String? academicYear;
  final String? rollNumber;
  final String? briefDescription;
  final String? keySkills;
  final String? supervisorName;
  final String? supervisorContact;
  final String? duration;
  final String? startDate;
  final String? endDate;
  final String? positionTitle;
  final bool isPaid;
  final int downloadCount;
  final Map<String, dynamic>? degree;
  final Map<String, dynamic>? major;
  final Map<String, dynamic>? college;
  final Map<String, dynamic>? university;
  final Map<String, dynamic>? industry;
  final Map<String, dynamic>? generatedContent;
  final Map<String, dynamic>? editedContent;
  final Map<String, dynamic>? generatedTitles;
  final List<String> selectedWorkKeywords;
  final String? descriptionSource;
  final Map<String, List<Map<String, dynamic>>>? sectionImages;
  final bool imagesEnabled;
  final String? errorMessage;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ReportModel({
    required this.id,
    this.projectTitle,
    this.internshipTitle,
    required this.status,
    this.academicYear,
    this.rollNumber,
    this.briefDescription,
    this.keySkills,
    this.supervisorName,
    this.supervisorContact,
    this.duration,
    this.startDate,
    this.endDate,
    this.positionTitle,
    this.isPaid = false,
    this.downloadCount = 0,
    this.degree,
    this.major,
    this.college,
    this.university,
    this.industry,
    this.generatedContent,
    this.editedContent,
    this.generatedTitles,
    this.selectedWorkKeywords = const [],
    this.descriptionSource,
    this.sectionImages,
    this.imagesEnabled = false,
    this.errorMessage,
    this.createdAt,
    this.updatedAt,
  });

  String get degreeName =>
      degree?['name']?.toString() ?? '';
  String get majorName =>
      major?['name']?.toString() ?? '';
  String get collegeName =>
      college?['name']?.toString() ?? '';
  String get universityName =>
      university?['name']?.toString() ?? '';
  String get industryName =>
      industry?['name']?.toString() ?? '';

  bool get isGenerating => status == 'generating';
  bool get isGenerated => status == 'generated' || status == 'edited' || status == 'final';
  bool get hasError => status == 'error';
  bool get isPending => status == 'pending';

  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      projectTitle: json['projectTitle'],
      internshipTitle: json['internshipTitle'],
      status: json['status'] ?? 'pending',
      academicYear: json['academicYear'],
      rollNumber: json['rollNumber'],
      briefDescription: json['briefDescription'],
      keySkills: json['keySkills'],
      supervisorName: json['supervisorName'],
      supervisorContact: json['supervisorContact'],
      duration: json['duration'],
      startDate: json['startDate'],
      endDate: json['endDate'],
      positionTitle: json['positionTitle'],
      isPaid: json['isPaid'] == true,
      downloadCount: json['downloadCount'] ?? 0,
      degree: json['degree'] is Map ? Map<String, dynamic>.from(json['degree']) : null,
      major: json['major'] is Map ? Map<String, dynamic>.from(json['major']) : null,
      college: json['college'] is Map ? Map<String, dynamic>.from(json['college']) : null,
      university: json['university'] is Map ? Map<String, dynamic>.from(json['university']) : null,
      industry: json['industry'] is Map ? Map<String, dynamic>.from(json['industry']) : null,
      generatedContent: json['generatedContent'] is Map
          ? Map<String, dynamic>.from(json['generatedContent'])
          : null,
      editedContent: json['editedContent'] is Map
          ? Map<String, dynamic>.from(json['editedContent'])
          : null,
      generatedTitles: json['generatedTitles'] is Map
          ? Map<String, dynamic>.from(json['generatedTitles'])
          : null,
      selectedWorkKeywords: json['selectedWorkKeywords'] is List
          ? List<String>.from(
              (json['selectedWorkKeywords'] as List).map((e) => e.toString()))
          : const [],
      descriptionSource: json['descriptionSource']?.toString(),
      sectionImages: _parseSectionImages(json['sectionImages']),
      imagesEnabled: json['imagesEnabled'] == true,
      errorMessage: json['errorMessage'],
      createdAt: json['createdAt'] != null ? DateTime.tryParse('${json['createdAt']}Z')?.toLocal() : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse('${json['updatedAt']}Z')?.toLocal() : null,
    );
  }

  static Map<String, List<Map<String, dynamic>>>? _parseSectionImages(dynamic raw) {
    if (raw is! Map) return null;
    final result = <String, List<Map<String, dynamic>>>{};
    raw.forEach((k, v) {
      if (v is List) {
        result[k.toString()] =
            v.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
      }
    });
    return result;
  }

  Map<String, dynamic> toCreateJson() => {
        if (projectTitle != null) 'projectTitle': projectTitle,
        if (internshipTitle != null) 'internshipTitle': internshipTitle,
        if (academicYear != null) 'academicYear': academicYear,
        if (rollNumber != null) 'rollNumber': rollNumber,
        if (briefDescription != null) 'briefDescription': briefDescription,
        if (keySkills != null) 'keySkills': keySkills,
        if (supervisorName != null) 'supervisorName': supervisorName,
        if (supervisorContact != null) 'supervisorContact': supervisorContact,
        if (duration != null) 'duration': duration,
        if (startDate != null) 'startDate': startDate,
        if (endDate != null) 'endDate': endDate,
        if (positionTitle != null) 'positionTitle': positionTitle,
      };
}
