import 'dart:convert';

class UserModel {
  final String id;
  final String email;
  final String name;
  final String role;
  final String? phone;
  final String? whatsapp;
  final String? gender;
  final String? villageCityName;
  final String? tehsil;
  final String? district;
  final String? state;
  final String? rollNumber;
  final String? enrollmentNumber;
  final String? semester;
  final String? department;
  final bool profileCompleted;
  final bool isActive;
  final bool emailVerified;
  final Map<String, dynamic>? degree;
  final Map<String, dynamic>? major;
  final Map<String, dynamic>? college;
  final Map<String, dynamic>? university;
  final Map<String, dynamic>? academicDepartment;
  final Map<String, dynamic>? industry;
  final String? supervisorName;
  final String? supervisorContact;
  final bool? industryProfileCustomized;
  final String? industryVillageCityName;
  final String? industryTehsil;
  final String? industryDistrict;
  final String? industryState;
  final String? industryWebsite;
  final String? industryGstNumber;
  final String? industryDetails;
  final String? industryType;
  final String? industrySubType;
  final List<String>? industryKeyActivities;
  final String? universityLogoOverride;
  final String? collegeLogoOverride;
  final DateTime? createdAt;

  const UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.phone,
    this.whatsapp,
    this.gender,
    this.villageCityName,
    this.tehsil,
    this.district,
    this.state,
    this.rollNumber,
    this.enrollmentNumber,
    this.semester,
    this.department,
    this.profileCompleted = false,
    this.isActive = true,
    this.emailVerified = false,
    this.degree,
    this.major,
    this.college,
    this.university,
    this.academicDepartment,
    this.industry,
    this.supervisorName,
    this.supervisorContact,
    this.industryProfileCustomized,
    this.industryVillageCityName,
    this.industryTehsil,
    this.industryDistrict,
    this.industryState,
    this.industryWebsite,
    this.industryGstNumber,
    this.industryDetails,
    this.industryType,
    this.industrySubType,
    this.industryKeyActivities,
    this.universityLogoOverride,
    this.collegeLogoOverride,
    this.createdAt,
  });

  bool get isAdmin => role == 'admin';

  int get profileCompletionPercent {
    final fields = [
      name.isNotEmpty,
      phone != null && phone!.isNotEmpty,
      gender != null && gender!.isNotEmpty,
      degree != null,
      major != null,
      college != null,
      university != null,
      rollNumber != null && rollNumber!.isNotEmpty,
      enrollmentNumber != null && enrollmentNumber!.isNotEmpty,
      semester != null && semester!.isNotEmpty,
      industry != null,
      supervisorName != null && supervisorName!.isNotEmpty,
    ];
    final filled = fields.where((f) => f).length;
    return ((filled / fields.length) * 100).round();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      role: json['role'] ?? 'student',
      phone: json['phone'],
      whatsapp: json['whatsapp'],
      gender: json['gender'],
      villageCityName: json['villageCityName'],
      tehsil: json['tehsil'],
      district: json['district'],
      state: json['state'],
      rollNumber: json['rollNumber'],
      enrollmentNumber: json['enrollmentNumber'],
      semester: json['semester'],
      department: json['department'],
      profileCompleted: json['profileCompleted'] == true,
      isActive: json['isActive'] != false,
      emailVerified: json['emailVerified'] == true,
      degree: json['degree'] is Map ? Map<String, dynamic>.from(json['degree']) : null,
      major: json['major'] is Map ? Map<String, dynamic>.from(json['major']) : null,
      college: json['college'] is Map ? Map<String, dynamic>.from(json['college']) : null,
      university: json['university'] is Map ? Map<String, dynamic>.from(json['university']) : null,
      academicDepartment: json['academicDepartment'] is Map
          ? Map<String, dynamic>.from(json['academicDepartment'])
          : null,
      industry: json['industry'] is Map ? Map<String, dynamic>.from(json['industry']) : null,
      supervisorName: json['supervisorName'],
      supervisorContact: json['supervisorContact'],
      industryProfileCustomized: json['industryProfileCustomized'],
      industryVillageCityName: json['industryVillageCityName'],
      industryTehsil: json['industryTehsil'],
      industryDistrict: json['industryDistrict'],
      industryState: json['industryState'],
      industryWebsite: json['industryWebsite'],
      industryGstNumber: json['industryGstNumber'],
      industryDetails: json['industryDetails'],
      industryType: json['industryType'],
      industrySubType: json['industrySubType'],
      industryKeyActivities: json['industryKeyActivities'] != null
          ? List<String>.from(json['industryKeyActivities'])
          : null,
      universityLogoOverride: json['universityLogoOverride'],
      collegeLogoOverride: json['collegeLogoOverride'],
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'email': email,
        'name': name,
        'role': role,
        'phone': phone,
        'whatsapp': whatsapp,
        'gender': gender,
        'villageCityName': villageCityName,
        'tehsil': tehsil,
        'district': district,
        'state': state,
        'rollNumber': rollNumber,
        'enrollmentNumber': enrollmentNumber,
        'semester': semester,
        'department': department,
        'profileCompleted': profileCompleted,
        'isActive': isActive,
        'emailVerified': emailVerified,
        'degree': degree,
        'major': major,
        'college': college,
        'university': university,
        'academicDepartment': academicDepartment,
        'industry': industry,
        'supervisorName': supervisorName,
        'supervisorContact': supervisorContact,
        'industryProfileCustomized': industryProfileCustomized,
        'industryVillageCityName': industryVillageCityName,
        'industryTehsil': industryTehsil,
        'industryDistrict': industryDistrict,
        'industryState': industryState,
        'industryWebsite': industryWebsite,
        'industryGstNumber': industryGstNumber,
        'industryDetails': industryDetails,
        'industryType': industryType,
        'industrySubType': industrySubType,
        'industryKeyActivities': industryKeyActivities,
        'universityLogoOverride': universityLogoOverride,
        'collegeLogoOverride': collegeLogoOverride,
      };

  String toJsonString() => jsonEncode(toJson());

  UserModel copyWith({
    String? phone,
    String? whatsapp,
    String? gender,
    String? villageCityName,
    String? tehsil,
    String? district,
    String? state,
    String? rollNumber,
    String? enrollmentNumber,
    String? semester,
    Map<String, dynamic>? degree,
    Map<String, dynamic>? major,
    Map<String, dynamic>? college,
    Map<String, dynamic>? university,
    Map<String, dynamic>? industry,
    String? supervisorName,
    String? supervisorContact,
  }) {
    return UserModel(
      id: id,
      email: email,
      name: name,
      role: role,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
      gender: gender ?? this.gender,
      villageCityName: villageCityName ?? this.villageCityName,
      tehsil: tehsil ?? this.tehsil,
      district: district ?? this.district,
      state: state ?? this.state,
      rollNumber: rollNumber ?? this.rollNumber,
      enrollmentNumber: enrollmentNumber ?? this.enrollmentNumber,
      semester: semester ?? this.semester,
      degree: degree ?? this.degree,
      major: major ?? this.major,
      college: college ?? this.college,
      university: university ?? this.university,
      industry: industry ?? this.industry,
      supervisorName: supervisorName ?? this.supervisorName,
      supervisorContact: supervisorContact ?? this.supervisorContact,
      department: department,
      profileCompleted: profileCompleted,
      isActive: isActive,
      emailVerified: emailVerified,
    );
  }
}
