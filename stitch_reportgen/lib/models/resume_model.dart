class ResumeEducation {
  final String? degreeName;
  final String? collegeUniversityName;
  final String? passingYear;
  final String? percentageCgpa;
  final String? location;
  final int sortOrder;

  const ResumeEducation({
    this.degreeName,
    this.collegeUniversityName,
    this.passingYear,
    this.percentageCgpa,
    this.location,
    this.sortOrder = 0,
  });

  factory ResumeEducation.fromJson(Map<String, dynamic> json) => ResumeEducation(
        degreeName: json['degreeName'],
        collegeUniversityName: json['collegeUniversityName'],
        passingYear: json['passingYear'],
        percentageCgpa: json['percentageCgpa'],
        location: json['location'],
        sortOrder: json['sortOrder'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'degreeName': degreeName,
        'collegeUniversityName': collegeUniversityName,
        'passingYear': passingYear,
        'percentageCgpa': percentageCgpa,
        'location': location,
        'sortOrder': sortOrder,
      };
}

class ResumeExperience {
  final String? companyName;
  final String? position;
  final String? duration;
  final String? location;
  final String? responsibilities;
  final List<String>? rawDutyKeywords;
  final String? enhancedDuties;
  final int sortOrder;

  const ResumeExperience({
    this.companyName,
    this.position,
    this.duration,
    this.location,
    this.responsibilities,
    this.rawDutyKeywords,
    this.enhancedDuties,
    this.sortOrder = 0,
  });

  factory ResumeExperience.fromJson(Map<String, dynamic> json) => ResumeExperience(
        companyName: json['companyName'],
        position: json['position'],
        duration: json['duration'],
        location: json['location'],
        responsibilities: json['responsibilities'],
        rawDutyKeywords: json['rawDutyKeywords'] != null
            ? List<String>.from(json['rawDutyKeywords'])
            : null,
        enhancedDuties: json['enhancedDuties'],
        sortOrder: json['sortOrder'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'companyName': companyName,
        'position': position,
        'duration': duration,
        'location': location,
        'responsibilities': responsibilities,
        'rawDutyKeywords': rawDutyKeywords,
        'enhancedDuties': enhancedDuties,
        'sortOrder': sortOrder,
      };
}

class ResumeProject {
  final String? title;
  final String? year;
  final String? projectUrl;
  final String? githubUrl;
  final String? description;
  final List<String>? rawKeywords;
  final String? enhancedDescription;
  final int sortOrder;

  const ResumeProject({
    this.title,
    this.year,
    this.projectUrl,
    this.githubUrl,
    this.description,
    this.rawKeywords,
    this.enhancedDescription,
    this.sortOrder = 0,
  });

  factory ResumeProject.fromJson(Map<String, dynamic> json) => ResumeProject(
        title: json['title'],
        year: json['year'],
        projectUrl: json['projectUrl'],
        githubUrl: json['githubUrl'],
        description: json['description'],
        rawKeywords: json['rawKeywords'] != null ? List<String>.from(json['rawKeywords']) : null,
        enhancedDescription: json['enhancedDescription'],
        sortOrder: json['sortOrder'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'year': year,
        'projectUrl': projectUrl,
        'githubUrl': githubUrl,
        'description': description,
        'rawKeywords': rawKeywords,
        'enhancedDescription': enhancedDescription,
        'sortOrder': sortOrder,
      };
}

class ResumeVolunteering {
  final String? organizationName;
  final String? role;
  final String? duration;
  final String? description;
  final List<String>? rawContributionKeywords;
  final String? enhancedContributions;
  final int sortOrder;

  const ResumeVolunteering({
    this.organizationName,
    this.role,
    this.duration,
    this.description,
    this.rawContributionKeywords,
    this.enhancedContributions,
    this.sortOrder = 0,
  });

  factory ResumeVolunteering.fromJson(Map<String, dynamic> json) => ResumeVolunteering(
        organizationName: json['organizationName'],
        role: json['role'],
        duration: json['duration'],
        description: json['description'],
        rawContributionKeywords: json['rawContributionKeywords'] != null
            ? List<String>.from(json['rawContributionKeywords'])
            : null,
        enhancedContributions: json['enhancedContributions'],
        sortOrder: json['sortOrder'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'organizationName': organizationName,
        'role': role,
        'duration': duration,
        'description': description,
        'rawContributionKeywords': rawContributionKeywords,
        'enhancedContributions': enhancedContributions,
        'sortOrder': sortOrder,
      };
}

class ResumeCertification {
  final String? certificationName;
  final String? issuingAuthority;
  final String? year;
  final int sortOrder;

  const ResumeCertification({
    this.certificationName,
    this.issuingAuthority,
    this.year,
    this.sortOrder = 0,
  });

  factory ResumeCertification.fromJson(Map<String, dynamic> json) => ResumeCertification(
        certificationName: json['certificationName'],
        issuingAuthority: json['issuingAuthority'],
        year: json['year'],
        sortOrder: json['sortOrder'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'certificationName': certificationName,
        'issuingAuthority': issuingAuthority,
        'year': year,
        'sortOrder': sortOrder,
      };
}

class ResumeLanguage {
  final String? languageName;
  final String? proficiency;
  final int sortOrder;

  const ResumeLanguage({
    this.languageName,
    this.proficiency,
    this.sortOrder = 0,
  });

  factory ResumeLanguage.fromJson(Map<String, dynamic> json) => ResumeLanguage(
        languageName: json['languageName'],
        proficiency: json['proficiency'],
        sortOrder: json['sortOrder'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'languageName': languageName,
        'proficiency': proficiency,
        'sortOrder': sortOrder,
      };
}

class ResumeModel {
  final String id;
  final String? title;
  final String? fullName;
  final String? address;
  final String? phone;
  final String? email;
  final String? photoUrl;
  final String? linkedinUrl;
  final String? githubUrl;
  final String? careerObjectiveRaw;
  final String? careerObjectiveEnhanced;
  final List<ResumeEducation> education;
  final List<ResumeExperience> experience;
  final List<String> skills;
  final List<String> technicalSkills;
  final List<String> coursework;
  final List<String> personalSkills;
  final List<ResumeProject> projects;
  final List<ResumeVolunteering> volunteering;
  final List<ResumeCertification> certifications;
  final List<ResumeLanguage> languages;
  final String status;
  final int downloadCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ResumeModel({
    required this.id,
    this.title,
    this.fullName,
    this.address,
    this.phone,
    this.email,
    this.photoUrl,
    this.linkedinUrl,
    this.githubUrl,
    this.careerObjectiveRaw,
    this.careerObjectiveEnhanced,
    this.education = const [],
    this.experience = const [],
    this.skills = const [],
    this.technicalSkills = const [],
    this.coursework = const [],
    this.personalSkills = const [],
    this.projects = const [],
    this.volunteering = const [],
    this.certifications = const [],
    this.languages = const [],
    this.status = 'draft',
    this.downloadCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  factory ResumeModel.fromJson(Map<String, dynamic> json) {
    return ResumeModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      title: json['title'],
      fullName: json['fullName'],
      address: json['address'],
      phone: json['phone'],
      email: json['email'],
      photoUrl: json['photoUrl'],
      linkedinUrl: json['linkedinUrl'],
      githubUrl: json['githubUrl'],
      careerObjectiveRaw: json['careerObjectiveRaw'],
      careerObjectiveEnhanced: json['careerObjectiveEnhanced'],
      education: (json['education'] as List<dynamic>?)
              ?.map((e) => ResumeEducation.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      experience: (json['experience'] as List<dynamic>?)
              ?.map((e) => ResumeExperience.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      skills: List<String>.from(json['skills'] ?? []),
      technicalSkills: List<String>.from(json['technicalSkills'] ?? []),
      coursework: List<String>.from(json['coursework'] ?? []),
      personalSkills: List<String>.from(json['personalSkills'] ?? []),
      projects: (json['projects'] as List<dynamic>?)
              ?.map((e) => ResumeProject.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      volunteering: (json['volunteering'] as List<dynamic>?)
              ?.map((e) => ResumeVolunteering.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      certifications: (json['certifications'] as List<dynamic>?)
              ?.map((e) => ResumeCertification.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      languages: (json['languages'] as List<dynamic>?)
              ?.map((e) => ResumeLanguage.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          [],
      status: json['status'] ?? 'draft',
      downloadCount: json['downloadCount'] ?? 0,
      createdAt: json['createdAt'] != null ? DateTime.tryParse('${json['createdAt']}Z')?.toLocal() : null,
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse('${json['updatedAt']}Z')?.toLocal() : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'fullName': fullName,
        'address': address,
        'phone': phone,
        'email': email,
        'photoUrl': photoUrl,
        'linkedinUrl': linkedinUrl,
        'githubUrl': githubUrl,
        'careerObjectiveRaw': careerObjectiveRaw,
        'careerObjectiveEnhanced': careerObjectiveEnhanced,
        'education': education.map((e) => e.toJson()).toList(),
        'experience': experience.map((e) => e.toJson()).toList(),
        'skills': skills,
        'technicalSkills': technicalSkills,
        'coursework': coursework,
        'personalSkills': personalSkills,
        'projects': projects.map((e) => e.toJson()).toList(),
        'volunteering': volunteering.map((e) => e.toJson()).toList(),
        'certifications': certifications.map((e) => e.toJson()).toList(),
        'languages': languages.map((e) => e.toJson()).toList(),
      };
}
