class DegreeModel {
  final String id;
  final String name;
  final bool isActive;

  const DegreeModel({required this.id, required this.name, this.isActive = true});

  factory DegreeModel.fromJson(Map<String, dynamic> json) => DegreeModel(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        name: json['name'] ?? '',
        isActive: json['isActive'] != false,
      );

  Map<String, dynamic> toRef() => {'_id': id, 'name': name};
}

class MajorModel {
  final String id;
  final String name;
  final String? degreeId;
  final bool isActive;

  const MajorModel({
    required this.id,
    required this.name,
    this.degreeId,
    this.isActive = true,
  });

  factory MajorModel.fromJson(Map<String, dynamic> json) {
    final degree = json['degree'];
    return MajorModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      degreeId: degree is Map ? degree['_id']?.toString() : degree?.toString(),
      isActive: json['isActive'] != false,
    );
  }

  Map<String, dynamic> toRef() => {'_id': id, 'name': name};
}

class UniversityModel {
  final String id;
  final String name;
  final String? state;
  final String? logo;
  final String approvalStatus;

  const UniversityModel({
    required this.id,
    required this.name,
    this.state,
    this.logo,
    this.approvalStatus = 'approved',
  });

  factory UniversityModel.fromJson(Map<String, dynamic> json) => UniversityModel(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        name: json['name'] ?? '',
        state: json['state'],
        logo: json['logo'],
        approvalStatus: json['approvalStatus'] ?? 'approved',
      );

  Map<String, dynamic> toRef() => {'_id': id, 'name': name};
}

class CollegeModel {
  final String id;
  final String name;
  final String? universityId;
  final String? state;
  final String? logo;
  final String approvalStatus;

  const CollegeModel({
    required this.id,
    required this.name,
    this.universityId,
    this.state,
    this.logo,
    this.approvalStatus = 'approved',
  });

  factory CollegeModel.fromJson(Map<String, dynamic> json) {
    final uni = json['university'];
    return CollegeModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      universityId: uni is Map ? uni['_id']?.toString() : uni?.toString(),
      state: json['state'],
      logo: json['logo'],
      approvalStatus: json['approvalStatus'] ?? 'approved',
    );
  }

  Map<String, dynamic> toRef() => {'_id': id, 'name': name};
}

class IndustryModel {
  final String id;
  final String name;
  final String? industryType;
  final String? industrySubType;
  final String? villageCityName;
  final String? district;
  final String? state;
  final String? website;
  final String? gstNumber;
  final String? industryDetails;
  final List<String>? keyActivities;
  final String approvalStatus;

  const IndustryModel({
    required this.id,
    required this.name,
    this.industryType,
    this.industrySubType,
    this.villageCityName,
    this.district,
    this.state,
    this.website,
    this.gstNumber,
    this.industryDetails,
    this.keyActivities,
    this.approvalStatus = 'approved',
  });

  factory IndustryModel.fromJson(Map<String, dynamic> json) => IndustryModel(
        id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
        name: json['name'] ?? '',
        industryType: json['industryType'],
        industrySubType: json['industrySubType'],
        villageCityName: json['villageCityName'],
        district: json['district'],
        state: json['state'],
        website: json['website'],
        gstNumber: json['gstNumber'],
        industryDetails: json['industryDetails'],
        keyActivities: json['keyActivities'] != null
            ? List<String>.from(json['keyActivities'])
            : null,
        approvalStatus: json['approvalStatus'] ?? 'approved',
      );

  Map<String, dynamic> toRef() => {'_id': id, 'name': name};
}

class DepartmentModel {
  final String id;
  final String name;
  final String? degreeId;

  const DepartmentModel({required this.id, required this.name, this.degreeId});

  factory DepartmentModel.fromJson(Map<String, dynamic> json) {
    final degree = json['degree'];
    return DepartmentModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      degreeId: degree is Map ? degree['_id']?.toString() : degree?.toString(),
    );
  }
}
