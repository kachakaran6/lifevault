/// Immutable domain entities matching PRD §10 Logical Data Model.
/// Domain layer has zero Flutter or database plugin imports.
library;

enum AllergyStatus {
  unknown('unknown', 'Not recorded'),
  confirmedNone('confirmed_none', 'No known allergies (user-confirmed)'),
  hasAllergies('has_allergies', 'Has recorded allergies');

  const AllergyStatus(this.id, this.label);
  final String id;
  final String label;

  static AllergyStatus fromId(String? id) => AllergyStatus.values.firstWhere(
    (e) => e.id == id,
    orElse: () => AllergyStatus.unknown,
  );
}

enum ConditionStatus {
  current('current', 'Current'),
  past('past', 'Past'),
  suspected('suspected', 'Suspected (unconfirmed)'),
  resolved('resolved', 'Resolved');

  const ConditionStatus(this.id, this.label);
  final String id;
  final String label;

  static ConditionStatus fromId(String? id) => ConditionStatus.values
      .firstWhere((e) => e.id == id, orElse: () => ConditionStatus.current);
}

enum AllergySeverity {
  mild('mild', 'Mild'),
  moderate('moderate', 'Moderate'),
  severe('severe', 'Severe'),
  unknown('unknown', 'Unknown');

  const AllergySeverity(this.id, this.label);
  final String id;
  final String label;

  static AllergySeverity fromId(String? id) => AllergySeverity.values
      .firstWhere((e) => e.id == id, orElse: () => AllergySeverity.unknown);
}

enum MedicalEventType {
  surgery('surgery', 'Surgery / Procedure'),
  treatment('treatment', 'Ongoing Treatment'),
  note('note', 'Important / Emergency Note');

  const MedicalEventType(this.id, this.label);
  final String id;
  final String label;

  static MedicalEventType fromId(String? id) => MedicalEventType.values
      .firstWhere((e) => e.id == id, orElse: () => MedicalEventType.note);
}

enum DocumentCategory {
  reports('reports', 'Reports'),
  imaging('imaging', 'Imaging'),
  prescriptions('prescriptions', 'Prescriptions'),
  hospitalRecords('hospital_records', 'Hospital Records'),
  vaccination('vaccination', 'Vaccination'),
  identity('identity', 'Identity'),
  insurance('insurance', 'Insurance'),
  other('other', 'Other');

  const DocumentCategory(this.id, this.label);
  final String id;
  final String label;

  static DocumentCategory fromId(String? id) => DocumentCategory.values
      .firstWhere((e) => e.id == id, orElse: () => DocumentCategory.other);
}

const List<String> kBloodGroups = [
  'Unknown / Not tested',
  'A+',
  'A-',
  'B+',
  'B-',
  'AB+',
  'AB-',
  'O+',
  'O-',
];

class PersonProfile {
  const PersonProfile({
    required this.id,
    required this.name,
    this.photoDocId,
    this.dob,
    this.approximateAge,
    this.gender,
    this.bloodGroup = 'Unknown / Not tested',
    this.bloodGroupConfirmed = false,
    this.heightCm,
    this.weightKg,
    this.vitalsUpdatedAt,
    this.address,
    this.relationship,
    this.notes,
    this.allergyStatus = AllergyStatus.unknown,
    this.archived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? photoDocId;
  final String? dob; // ISO yyyy-MM-dd
  final int? approximateAge;
  final String? gender;
  final String bloodGroup;
  final bool bloodGroupConfirmed;
  final double? heightCm;
  final double? weightKg;
  final String? vitalsUpdatedAt;
  final String? address;
  final String? relationship;
  final String? notes;
  final AllergyStatus allergyStatus;
  final bool archived;
  final String createdAt;
  final String updatedAt;

  bool get isBloodGroupKnown =>
      bloodGroup != 'Unknown / Not tested' && bloodGroup.trim().isNotEmpty;

  PersonProfile copyWith({
    String? name,
    String? photoDocId,
    String? dob,
    int? approximateAge,
    String? gender,
    String? bloodGroup,
    bool? bloodGroupConfirmed,
    double? heightCm,
    double? weightKg,
    String? vitalsUpdatedAt,
    String? address,
    String? relationship,
    String? notes,
    AllergyStatus? allergyStatus,
    bool? archived,
    String? updatedAt,
  }) => PersonProfile(
    id: id,
    name: name ?? this.name,
    photoDocId: photoDocId ?? this.photoDocId,
    dob: dob ?? this.dob,
    approximateAge: approximateAge ?? this.approximateAge,
    gender: gender ?? this.gender,
    bloodGroup: bloodGroup ?? this.bloodGroup,
    bloodGroupConfirmed: bloodGroupConfirmed ?? this.bloodGroupConfirmed,
    heightCm: heightCm ?? this.heightCm,
    weightKg: weightKg ?? this.weightKg,
    vitalsUpdatedAt: vitalsUpdatedAt ?? this.vitalsUpdatedAt,
    address: address ?? this.address,
    relationship: relationship ?? this.relationship,
    notes: notes ?? this.notes,
    allergyStatus: allergyStatus ?? this.allergyStatus,
    archived: archived ?? this.archived,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'photo_doc_id': photoDocId,
    'dob': dob,
    'approximate_age': approximateAge,
    'gender': gender,
    'blood_group': bloodGroup,
    'blood_group_confirmed': bloodGroupConfirmed ? 1 : 0,
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'vitals_updated_at': vitalsUpdatedAt,
    'address': address,
    'relationship': relationship,
    'notes': notes,
    'allergy_status': allergyStatus.id,
    'archived': archived ? 1 : 0,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory PersonProfile.fromMap(Map<String, Object?> m) => PersonProfile(
    id: m['id']! as String,
    name: m['name']! as String,
    photoDocId: m['photo_doc_id'] as String?,
    dob: m['dob'] as String?,
    approximateAge: m['approximate_age'] as int?,
    gender: m['gender'] as String?,
    bloodGroup: (m['blood_group'] as String?) ?? 'Unknown / Not tested',
    bloodGroupConfirmed: (m['blood_group_confirmed'] as int? ?? 0) == 1,
    heightCm: (m['height_cm'] as num?)?.toDouble(),
    weightKg: (m['weight_kg'] as num?)?.toDouble(),
    vitalsUpdatedAt: m['vitals_updated_at'] as String?,
    address: m['address'] as String?,
    relationship: m['relationship'] as String?,
    notes: m['notes'] as String?,
    allergyStatus: AllergyStatus.fromId(m['allergy_status'] as String?),
    archived: (m['archived'] as int? ?? 0) == 1,
    createdAt: m['created_at']! as String,
    updatedAt: m['updated_at']! as String,
  );
}

class MedicalCondition {
  const MedicalCondition({
    required this.id,
    required this.personId,
    required this.name,
    this.status = ConditionStatus.current,
    this.diagnosedDate,
    this.isApproximateDate = false,
    this.doctorId,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String personId;
  final String name;
  final ConditionStatus status;
  final String? diagnosedDate;
  final bool isApproximateDate;
  final String? doctorId;
  final String? notes;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'person_id': personId,
    'name': name,
    'status': status.id,
    'diagnosed_date': diagnosedDate,
    'is_approximate_date': isApproximateDate ? 1 : 0,
    'doctor_id': doctorId,
    'notes': notes,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory MedicalCondition.fromMap(Map<String, Object?> m) => MedicalCondition(
    id: m['id']! as String,
    personId: m['person_id']! as String,
    name: m['name']! as String,
    status: ConditionStatus.fromId(m['status'] as String?),
    diagnosedDate: m['diagnosed_date'] as String?,
    isApproximateDate: (m['is_approximate_date'] as int? ?? 0) == 1,
    doctorId: m['doctor_id'] as String?,
    notes: m['notes'] as String?,
    createdAt: m['created_at']! as String,
    updatedAt: m['updated_at']! as String,
  );
}

class Allergy {
  const Allergy({
    required this.id,
    required this.personId,
    required this.substance,
    this.reaction,
    this.severity = AllergySeverity.unknown,
    this.notes,
    this.confirmed = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String personId;
  final String substance;
  final String? reaction;
  final AllergySeverity severity;
  final String? notes;
  final bool confirmed;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'person_id': personId,
    'substance': substance,
    'reaction': reaction,
    'severity': severity.id,
    'notes': notes,
    'confirmed': confirmed ? 1 : 0,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory Allergy.fromMap(Map<String, Object?> m) => Allergy(
    id: m['id']! as String,
    personId: m['person_id']! as String,
    substance: m['substance']! as String,
    reaction: m['reaction'] as String?,
    severity: AllergySeverity.fromId(m['severity'] as String?),
    notes: m['notes'] as String?,
    confirmed: (m['confirmed'] as int? ?? 0) == 1,
    createdAt: m['created_at']! as String,
    updatedAt: m['updated_at']! as String,
  );
}

class Medication {
  const Medication({
    required this.id,
    required this.personId,
    required this.name,
    this.strength,
    this.dose,
    this.route,
    this.frequency,
    this.purpose,
    this.startDate,
    this.endDate,
    this.isActive = true,
    this.prescriber,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String personId;
  final String name;
  final String? strength;
  final String? dose;
  final String? route;
  final String? frequency;
  final String? purpose;
  final String? startDate;
  final String? endDate;
  final bool isActive;
  final String? prescriber;
  final String? notes;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'person_id': personId,
    'name': name,
    'strength': strength,
    'dose': dose,
    'route': route,
    'frequency': frequency,
    'purpose': purpose,
    'start_date': startDate,
    'end_date': endDate,
    'is_active': isActive ? 1 : 0,
    'prescriber': prescriber,
    'notes': notes,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory Medication.fromMap(Map<String, Object?> m) => Medication(
    id: m['id']! as String,
    personId: m['person_id']! as String,
    name: m['name']! as String,
    strength: m['strength'] as String?,
    dose: m['dose'] as String?,
    route: m['route'] as String?,
    frequency: m['frequency'] as String?,
    purpose: m['purpose'] as String?,
    startDate: m['start_date'] as String?,
    endDate: m['end_date'] as String?,
    isActive: (m['is_active'] as int? ?? 1) == 1,
    prescriber: m['prescriber'] as String?,
    notes: m['notes'] as String?,
    createdAt: m['created_at']! as String,
    updatedAt: m['updated_at']! as String,
  );
}

class MedicalEvent {
  const MedicalEvent({
    required this.id,
    required this.personId,
    required this.eventType,
    required this.title,
    this.eventDate,
    this.isApproximateDate = false,
    this.provider,
    this.notes,
    this.linkedDocumentId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String personId;
  final MedicalEventType eventType;
  final String title;
  final String? eventDate;
  final bool isApproximateDate;
  final String? provider;
  final String? notes;
  final String? linkedDocumentId;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'person_id': personId,
    'event_type': eventType.id,
    'title': title,
    'event_date': eventDate,
    'is_approximate_date': isApproximateDate ? 1 : 0,
    'provider': provider,
    'notes': notes,
    'linked_document_id': linkedDocumentId,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory MedicalEvent.fromMap(Map<String, Object?> m) => MedicalEvent(
    id: m['id']! as String,
    personId: m['person_id']! as String,
    eventType: MedicalEventType.fromId(m['event_type'] as String?),
    title: m['title']! as String,
    eventDate: m['event_date'] as String?,
    isApproximateDate: (m['is_approximate_date'] as int? ?? 0) == 1,
    provider: m['provider'] as String?,
    notes: m['notes'] as String?,
    linkedDocumentId: m['linked_document_id'] as String?,
    createdAt: m['created_at']! as String,
    updatedAt: m['updated_at']! as String,
  );
}

class VaultDocument {
  const VaultDocument({
    required this.id,
    required this.personId,
    required this.title,
    this.category = DocumentCategory.other,
    required this.blobId,
    required this.mimeType,
    required this.fileExtension,
    required this.sizeBytes,
    this.documentDate,
    required this.importedAt,
    this.notes,
    required this.updatedAt,
  });

  final String id;
  final String personId;
  final String title;
  final DocumentCategory category;
  final String blobId; // Encrypted file name inside vault/ without extension
  final String mimeType;
  final String fileExtension;
  final int sizeBytes;
  final String? documentDate; // Distinct from importedAt per PRD
  final String importedAt;
  final String? notes;
  final String updatedAt;

  bool get isImage => mimeType == 'image/jpeg' || mimeType == 'image/png';
  bool get isPdf => mimeType == 'application/pdf';

  Map<String, Object?> toMap() => {
    'id': id,
    'person_id': personId,
    'title': title,
    'category': category.id,
    'blob_id': blobId,
    'mime_type': mimeType,
    'file_extension': fileExtension,
    'size_bytes': sizeBytes,
    'document_date': documentDate,
    'imported_at': importedAt,
    'notes': notes,
    'updated_at': updatedAt,
  };

  factory VaultDocument.fromMap(Map<String, Object?> m) => VaultDocument(
    id: m['id']! as String,
    personId: m['person_id']! as String,
    title: m['title']! as String,
    category: DocumentCategory.fromId(m['category'] as String?),
    blobId: m['blob_id']! as String,
    mimeType: m['mime_type']! as String,
    fileExtension: m['file_extension']! as String,
    sizeBytes: (m['size_bytes'] as int?) ?? 0,
    documentDate: m['document_date'] as String?,
    importedAt: m['imported_at']! as String,
    notes: m['notes'] as String?,
    updatedAt: m['updated_at']! as String,
  );
}

class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.name,
    this.relationshipType,
    required this.phone,
    this.alternatePhone,
    this.address,
    this.notes,
    this.priority = 1,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? relationshipType;
  final String phone;
  final String? alternatePhone;
  final String? address;
  final String? notes;
  final int priority;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'relationship_type': relationshipType,
    'phone': phone,
    'alternate_phone': alternatePhone,
    'address': address,
    'notes': notes,
    'priority': priority,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory EmergencyContact.fromMap(Map<String, Object?> m) => EmergencyContact(
    id: m['id']! as String,
    name: m['name']! as String,
    relationshipType: m['relationship_type'] as String?,
    phone: m['phone']! as String,
    alternatePhone: m['alternate_phone'] as String?,
    address: m['address'] as String?,
    notes: m['notes'] as String?,
    priority: (m['priority'] as int?) ?? 1,
    createdAt: m['created_at']! as String,
    updatedAt: m['updated_at']! as String,
  );
}

class ProfileContactLink {
  const ProfileContactLink({
    required this.personId,
    required this.contactId,
    this.isPrimary = false,
    this.priority = 1,
  });

  final String personId;
  final String contactId;
  final bool isPrimary;
  final int priority;

  Map<String, Object?> toMap() => {
    'person_id': personId,
    'contact_id': contactId,
    'is_primary': isPrimary ? 1 : 0,
    'priority': priority,
  };

  factory ProfileContactLink.fromMap(Map<String, Object?> m) =>
      ProfileContactLink(
        personId: m['person_id']! as String,
        contactId: m['contact_id']! as String,
        isPrimary: (m['is_primary'] as int? ?? 0) == 1,
        priority: (m['priority'] as int?) ?? 1,
      );
}

class Doctor {
  const Doctor({
    required this.id,
    required this.name,
    this.specialty,
    this.clinic,
    this.phone,
    this.alternatePhone,
    this.address,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? specialty;
  final String? clinic;
  final String? phone;
  final String? alternatePhone;
  final String? address;
  final String? notes;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'specialty': specialty,
    'clinic': clinic,
    'phone': phone,
    'alternate_phone': alternatePhone,
    'address': address,
    'notes': notes,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory Doctor.fromMap(Map<String, Object?> m) => Doctor(
    id: m['id']! as String,
    name: m['name']! as String,
    specialty: m['specialty'] as String?,
    clinic: m['clinic'] as String?,
    phone: m['phone'] as String?,
    alternatePhone: m['alternate_phone'] as String?,
    address: m['address'] as String?,
    notes: m['notes'] as String?,
    createdAt: m['created_at']! as String,
    updatedAt: m['updated_at']! as String,
  );
}

class ProfileDoctorLink {
  const ProfileDoctorLink({
    required this.personId,
    required this.doctorId,
    this.isPrimary = false,
  });

  final String personId;
  final String doctorId;
  final bool isPrimary;

  Map<String, Object?> toMap() => {
    'person_id': personId,
    'doctor_id': doctorId,
    'is_primary': isPrimary ? 1 : 0,
  };

  factory ProfileDoctorLink.fromMap(Map<String, Object?> m) =>
      ProfileDoctorLink(
        personId: m['person_id']! as String,
        doctorId: m['doctor_id']! as String,
        isPrimary: (m['is_primary'] as int? ?? 0) == 1,
      );
}

class Hospital {
  const Hospital({
    required this.id,
    required this.name,
    this.address,
    this.area,
    this.phone,
    this.emergencyPhone,
    this.facilities,
    this.latitude,
    this.longitude,
    this.notes,
    this.lastVerifiedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? address;
  final String? area;
  final String? phone;
  final String? emergencyPhone;
  final String? facilities;
  final double? latitude;
  final double? longitude;
  final String? notes;
  final String? lastVerifiedAt;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'address': address,
    'area': area,
    'phone': phone,
    'emergency_phone': emergencyPhone,
    'facilities': facilities,
    'latitude': latitude,
    'longitude': longitude,
    'notes': notes,
    'last_verified_at': lastVerifiedAt,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory Hospital.fromMap(Map<String, Object?> m) => Hospital(
    id: m['id']! as String,
    name: m['name']! as String,
    address: m['address'] as String?,
    area: m['area'] as String?,
    phone: m['phone'] as String?,
    emergencyPhone: m['emergency_phone'] as String?,
    facilities: m['facilities'] as String?,
    latitude: (m['latitude'] as num?)?.toDouble(),
    longitude: (m['longitude'] as num?)?.toDouble(),
    notes: m['notes'] as String?,
    lastVerifiedAt: m['last_verified_at'] as String?,
    createdAt: m['created_at']! as String,
    updatedAt: m['updated_at']! as String,
  );
}

class InsurancePolicy {
  const InsurancePolicy({
    required this.id,
    required this.personId,
    required this.provider,
    this.policyholder,
    this.policyNumber,
    this.coverageAmount,
    this.startDate,
    this.expiryDate,
    this.tpa,
    this.helplinePhone,
    this.cashlessHelpline,
    this.documentId,
    this.notes,
    this.lastVerifiedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String personId;
  final String provider;
  final String? policyholder;
  final String? policyNumber;
  final String? coverageAmount;
  final String? startDate;
  final String? expiryDate;
  final String? tpa;
  final String? helplinePhone;
  final String? cashlessHelpline;
  final String? documentId;
  final String? notes;
  final String? lastVerifiedAt;
  final String createdAt;
  final String updatedAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'person_id': personId,
    'provider': provider,
    'policyholder': policyholder,
    'policy_number': policyNumber,
    'coverage_amount': coverageAmount,
    'start_date': startDate,
    'expiry_date': expiryDate,
    'tpa': tpa,
    'helpline_phone': helplinePhone,
    'cashless_helpline': cashlessHelpline,
    'document_id': documentId,
    'notes': notes,
    'last_verified_at': lastVerifiedAt,
    'created_at': createdAt,
    'updated_at': updatedAt,
  };

  factory InsurancePolicy.fromMap(Map<String, Object?> m) => InsurancePolicy(
    id: m['id']! as String,
    personId: m['person_id']! as String,
    provider: m['provider']! as String,
    policyholder: m['policyholder'] as String?,
    policyNumber: m['policy_number'] as String?,
    coverageAmount: m['coverage_amount'] as String?,
    startDate: m['start_date'] as String?,
    expiryDate: m['expiry_date'] as String?,
    tpa: m['tpa'] as String?,
    helplinePhone: m['helpline_phone'] as String?,
    cashlessHelpline: m['cashless_helpline'] as String?,
    documentId: m['document_id'] as String?,
    notes: m['notes'] as String?,
    lastVerifiedAt: m['last_verified_at'] as String?,
    createdAt: m['created_at']! as String,
    updatedAt: m['updated_at']! as String,
  );
}

class AppSettings {
  const AppSettings({
    this.onboardingCompleted = false,
    this.appLockEnabled = false,
    this.biometricEnabled = false,
    this.lockTimeoutSeconds = 60,
    this.secureScreenEnabled = false,
    this.themeMode = 'system',
    this.accentId = 'ocean',
    this.languageCode = 'en',
    this.lastBackupAt,
    this.lastBackupSizeBytes,
  });

  final bool onboardingCompleted;
  final bool appLockEnabled;
  final bool biometricEnabled;
  final int lockTimeoutSeconds;
  final bool secureScreenEnabled;
  final String themeMode;
  final String accentId;
  final String languageCode;
  final String? lastBackupAt;
  final int? lastBackupSizeBytes;

  AppSettings copyWith({
    bool? onboardingCompleted,
    bool? appLockEnabled,
    bool? biometricEnabled,
    int? lockTimeoutSeconds,
    bool? secureScreenEnabled,
    String? themeMode,
    String? accentId,
    String? languageCode,
    String? lastBackupAt,
    int? lastBackupSizeBytes,
  }) => AppSettings(
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    appLockEnabled: appLockEnabled ?? this.appLockEnabled,
    biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    lockTimeoutSeconds: lockTimeoutSeconds ?? this.lockTimeoutSeconds,
    secureScreenEnabled: secureScreenEnabled ?? this.secureScreenEnabled,
    themeMode: themeMode ?? this.themeMode,
    accentId: accentId ?? this.accentId,
    languageCode: languageCode ?? this.languageCode,
    lastBackupAt: lastBackupAt ?? this.lastBackupAt,
    lastBackupSizeBytes: lastBackupSizeBytes ?? this.lastBackupSizeBytes,
  );

  Map<String, Object?> toMap() => {
    'id': 1,
    'onboarding_completed': onboardingCompleted ? 1 : 0,
    'app_lock_enabled': appLockEnabled ? 1 : 0,
    'biometric_enabled': biometricEnabled ? 1 : 0,
    'lock_timeout_seconds': lockTimeoutSeconds,
    'secure_screen_enabled': secureScreenEnabled ? 1 : 0,
    'theme_mode': themeMode,
    'accent_id': accentId,
    'language_code': languageCode,
    'last_backup_at': lastBackupAt,
    'last_backup_size_bytes': lastBackupSizeBytes,
  };

  factory AppSettings.fromMap(Map<String, Object?> m) => AppSettings(
    onboardingCompleted: (m['onboarding_completed'] as int? ?? 0) == 1,
    appLockEnabled: (m['app_lock_enabled'] as int? ?? 0) == 1,
    biometricEnabled: (m['biometric_enabled'] as int? ?? 0) == 1,
    lockTimeoutSeconds: (m['lock_timeout_seconds'] as int?) ?? 60,
    secureScreenEnabled: (m['secure_screen_enabled'] as int? ?? 0) == 1,
    themeMode: (m['theme_mode'] as String?) ?? 'system',
    accentId: (m['accent_id'] as String?) ?? 'ocean',
    languageCode: (m['language_code'] as String?) ?? 'en',
    lastBackupAt: m['last_backup_at'] as String?,
    lastBackupSizeBytes: m['last_backup_size_bytes'] as int?,
  );
}

/// Complete read-optimised snapshot for Emergency Mode in exact PRD order.
class EmergencySummary {
  const EmergencySummary({
    required this.profile,
    required this.allergies,
    required this.conditions,
    required this.activeMedications,
    required this.events,
    required this.primaryDoctor,
    required this.emergencyContacts,
    required this.insurancePolicies,
    required this.recentDocuments,
    required this.savedHospitals,
  });

  final PersonProfile profile;
  final List<Allergy> allergies;
  final List<MedicalCondition> conditions;
  final List<Medication> activeMedications;
  final List<MedicalEvent> events;
  final Doctor? primaryDoctor;
  final List<EmergencyContact> emergencyContacts;
  final List<InsurancePolicy> insurancePolicies;
  final List<VaultDocument> recentDocuments;
  final List<Hospital> savedHospitals;
}

class ProfileDeletionImpact {
  const ProfileDeletionImpact({
    required this.conditionsCount,
    required this.allergiesCount,
    required this.medicationsCount,
    required this.eventsCount,
    required this.documentsCount,
    required this.insuranceCount,
  });

  final int conditionsCount;
  final int allergiesCount;
  final int medicationsCount;
  final int eventsCount;
  final int documentsCount;
  final int insuranceCount;

  int get total =>
      conditionsCount +
      allergiesCount +
      medicationsCount +
      eventsCount +
      documentsCount +
      insuranceCount;
}

enum SearchHitType {
  person('Person'),
  document('Document'),
  doctor('Doctor'),
  hospital('Hospital'),
  contact('Contact');

  const SearchHitType(this.label);
  final String label;
}

class SearchHit {
  const SearchHit({
    required this.type,
    required this.id,
    required this.title,
    required this.subtitle,
    this.personId,
  });

  final SearchHitType type;
  final String id;
  final String title;
  final String subtitle;
  final String? personId;
}
