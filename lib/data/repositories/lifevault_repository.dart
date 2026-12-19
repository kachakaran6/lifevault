import 'dart:typed_data';

import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/errors/app_failure.dart';
import '../../domain/entities/entities.dart';
import '../database/local_database.dart';
import '../file_vault/encrypted_file_vault.dart';

/// Unified offline repository over the encrypted SQLCipher DB & file vault.
class LifeVaultRepository {
  LifeVaultRepository({required this.database, required this.fileVault});

  final LocalDatabase database;
  final EncryptedFileVault fileVault;
  static const _uuid = Uuid();

  String _nowIso() => DateTime.now().toUtc().toIso8601String();
  Database get _db => database.raw;

  // ---------------------------------------------------------------------------
  // App Settings
  // ---------------------------------------------------------------------------
  Future<AppSettings> getSettings() async {
    final rows = await _db.query('app_settings', where: 'id = 1', limit: 1);
    if (rows.isEmpty) return const AppSettings();
    return AppSettings.fromMap(rows.first);
  }

  Future<void> updateSettings(AppSettings settings) async {
    await _db.insert(
      'app_settings',
      settings.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // Profiles
  // ---------------------------------------------------------------------------
  Future<List<PersonProfile>> getProfiles({
    bool includeArchived = false,
  }) async {
    final rows = await _db.query(
      'person_profiles',
      where: includeArchived ? null : 'archived = 0',
      orderBy: 'updated_at DESC',
    );
    return rows.map(PersonProfile.fromMap).toList();
  }

  Future<PersonProfile?> getProfileById(String id) async {
    final rows = await _db.query(
      'person_profiles',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PersonProfile.fromMap(rows.first);
  }

  Future<PersonProfile> saveProfile(PersonProfile profile) async {
    final now = _nowIso();
    final updated = profile.copyWith(updatedAt: now);
    await _db.insert(
      'person_profiles',
      updated.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return updated;
  }

  Future<PersonProfile> createProfile({
    required String name,
    String? dob,
    int? approximateAge,
    String? gender,
    String bloodGroup = 'Unknown / Not tested',
    bool bloodGroupConfirmed = false,
    double? heightCm,
    double? weightKg,
    String? address,
    String? relationship,
    String? notes,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw const AppFailure(
        code: FailureCode.validation,
        message: 'Full name is required.',
      );
    }
    final now = _nowIso();
    final profile = PersonProfile(
      id: _uuid.v4(),
      name: cleanName,
      dob: dob,
      approximateAge: approximateAge,
      gender: gender?.trim().isEmpty == true ? null : gender?.trim(),
      bloodGroup: bloodGroup,
      bloodGroupConfirmed: bloodGroupConfirmed,
      heightCm: heightCm,
      weightKg: weightKg,
      vitalsUpdatedAt: (heightCm != null || weightKg != null) ? now : null,
      address: address?.trim().isEmpty == true ? null : address?.trim(),
      relationship: relationship?.trim().isEmpty == true
          ? null
          : relationship?.trim(),
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await _db.insert('person_profiles', profile.toMap());
    return profile;
  }

  Future<void> setProfileArchived(String id, bool archived) async {
    await _db.update(
      'person_profiles',
      {'archived': archived ? 1 : 0, 'updated_at': _nowIso()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<ProfileDeletionImpact> getProfileDeletionImpact(
    String personId,
  ) async {
    Future<int> count(String table) async {
      final res = await _db.rawQuery(
        'SELECT COUNT(*) AS c FROM $table WHERE person_id = ?',
        [personId],
      );
      return Sqflite.firstIntValue(res) ?? 0;
    }

    return ProfileDeletionImpact(
      conditionsCount: await count('medical_conditions'),
      allergiesCount: await count('allergies'),
      medicationsCount: await count('medications'),
      eventsCount: await count('medical_events'),
      documentsCount: await count('documents'),
      insuranceCount: await count('insurance_policies'),
    );
  }

  Future<void> deleteProfilePermanently(String personId) async {
    final docRows = await _db.query(
      'documents',
      columns: ['blob_id'],
      where: 'person_id = ?',
      whereArgs: [personId],
    );
    final blobIds = docRows.map((r) => r['blob_id']! as String).toList();

    await database.transaction((txn) async {
      await txn.delete(
        'person_profiles',
        where: 'id = ?',
        whereArgs: [personId],
      );
    });

    for (final blobId in blobIds) {
      await fileVault.deleteBlob(blobId);
    }
  }

  Future<void> _touchProfile(String personId) async {
    await _db.update(
      'person_profiles',
      {'updated_at': _nowIso()},
      where: 'id = ?',
      whereArgs: [personId],
    );
  }

  // ---------------------------------------------------------------------------
  // Medical Conditions
  // ---------------------------------------------------------------------------
  Future<List<MedicalCondition>> getConditions(String personId) async {
    final rows = await _db.query(
      'medical_conditions',
      where: 'person_id = ?',
      whereArgs: [personId],
      orderBy:
          "CASE status WHEN 'current' THEN 0 WHEN 'suspected' THEN 1 WHEN 'past' THEN 2 ELSE 3 END, updated_at DESC",
    );
    return rows.map(MedicalCondition.fromMap).toList();
  }

  Future<void> saveCondition(MedicalCondition condition) async {
    await _db.insert(
      'medical_conditions',
      condition.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _touchProfile(condition.personId);
  }

  Future<void> deleteCondition(String id, String personId) async {
    await _db.delete('medical_conditions', where: 'id = ?', whereArgs: [id]);
    await _touchProfile(personId);
  }

  // ---------------------------------------------------------------------------
  // Allergies & explicit confirmation semantics
  // ---------------------------------------------------------------------------
  Future<List<Allergy>> getAllergies(String personId) async {
    final rows = await _db.query(
      'allergies',
      where: 'person_id = ?',
      whereArgs: [personId],
      orderBy:
          "CASE severity WHEN 'severe' THEN 0 WHEN 'moderate' THEN 1 WHEN 'mild' THEN 2 ELSE 3 END, updated_at DESC",
    );
    return rows.map(Allergy.fromMap).toList();
  }

  Future<void> saveAllergy(Allergy allergy) async {
    await database.transaction((txn) async {
      await txn.insert(
        'allergies',
        allergy.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.update(
        'person_profiles',
        {
          'allergy_status': AllergyStatus.hasAllergies.id,
          'updated_at': _nowIso(),
        },
        where: 'id = ?',
        whereArgs: [allergy.personId],
      );
    });
  }

  Future<void> deleteAllergy(String id, String personId) async {
    await database.transaction((txn) async {
      await txn.delete('allergies', where: 'id = ?', whereArgs: [id]);
      final remaining = await txn.query(
        'allergies',
        where: 'person_id = ?',
        whereArgs: [personId],
      );
      if (remaining.isEmpty) {
        await txn.update(
          'person_profiles',
          {'allergy_status': AllergyStatus.unknown.id, 'updated_at': _nowIso()},
          where: 'id = ?',
          whereArgs: [personId],
        );
      } else {
        await txn.update(
          'person_profiles',
          {'updated_at': _nowIso()},
          where: 'id = ?',
          whereArgs: [personId],
        );
      }
    });
  }

  /// Explicitly marks a profile as "No known allergies (user-confirmed)".
  /// Never set automatically for an empty list.
  Future<void> confirmNoKnownAllergies(String personId) async {
    await database.transaction((txn) async {
      final existing = await txn.query(
        'allergies',
        where: 'person_id = ?',
        whereArgs: [personId],
      );
      if (existing.isNotEmpty) {
        throw const AppFailure(
          code: FailureCode.validation,
          message:
              'Remove existing allergy entries before confirming no known allergies.',
        );
      }
      await txn.update(
        'person_profiles',
        {
          'allergy_status': AllergyStatus.confirmedNone.id,
          'updated_at': _nowIso(),
        },
        where: 'id = ?',
        whereArgs: [personId],
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Medications
  // ---------------------------------------------------------------------------
  Future<List<Medication>> getMedications(String personId) async {
    final rows = await _db.query(
      'medications',
      where: 'person_id = ?',
      whereArgs: [personId],
      orderBy: 'is_active DESC, updated_at DESC',
    );
    return rows.map(Medication.fromMap).toList();
  }

  Future<void> saveMedication(Medication medication) async {
    await _db.insert(
      'medications',
      medication.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _touchProfile(medication.personId);
  }

  Future<void> deleteMedication(String id, String personId) async {
    await _db.delete('medications', where: 'id = ?', whereArgs: [id]);
    await _touchProfile(personId);
  }

  // ---------------------------------------------------------------------------
  // Medical Events (Surgeries, Ongoing Treatment, Important Notes)
  // ---------------------------------------------------------------------------
  Future<List<MedicalEvent>> getMedicalEvents(
    String personId, {
    MedicalEventType? type,
  }) async {
    final rows = await _db.query(
      'medical_events',
      where: type == null
          ? 'person_id = ?'
          : 'person_id = ? AND event_type = ?',
      whereArgs: type == null ? [personId] : [personId, type.id],
      orderBy: 'COALESCE(event_date, updated_at) DESC',
    );
    return rows.map(MedicalEvent.fromMap).toList();
  }

  Future<void> saveMedicalEvent(MedicalEvent event) async {
    await _db.insert(
      'medical_events',
      event.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _touchProfile(event.personId);
  }

  Future<void> deleteMedicalEvent(String id, String personId) async {
    await _db.delete('medical_events', where: 'id = ?', whereArgs: [id]);
    await _touchProfile(personId);
  }

  // ---------------------------------------------------------------------------
  // Document Vault
  // ---------------------------------------------------------------------------
  Future<List<VaultDocument>> getDocuments({
    String? personId,
    DocumentCategory? category,
    bool sortByDocumentDate = true,
  }) async {
    final whereParts = <String>[];
    final args = <Object?>[];
    if (personId != null) {
      whereParts.add('person_id = ?');
      args.add(personId);
    }
    if (category != null) {
      whereParts.add('category = ?');
      args.add(category.id);
    }
    final orderBy = sortByDocumentDate
        ? 'COALESCE(document_date, imported_at) DESC'
        : 'imported_at DESC';
    final rows = await _db.query(
      'documents',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: orderBy,
    );
    return rows.map(VaultDocument.fromMap).toList();
  }

  Future<VaultDocument> importDocument({
    required String personId,
    required String title,
    required DocumentCategory category,
    required Uint8List fileBytes,
    required String mimeType,
    required String fileExtension,
    String? documentDate,
    String? notes,
  }) async {
    final docId = _uuid.v4();
    final now = _nowIso();
    final blobId = await fileVault.storeEncrypted(
      documentId: docId,
      plaintextBytes: fileBytes,
    );

    final doc = VaultDocument(
      id: docId,
      personId: personId,
      title: title.trim(),
      category: category,
      blobId: blobId,
      mimeType: mimeType,
      fileExtension: fileExtension.toLowerCase(),
      sizeBytes: fileBytes.length,
      documentDate: documentDate,
      importedAt: now,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      updatedAt: now,
    );

    try {
      await _db.insert('documents', doc.toMap());
      await _touchProfile(personId);
      return doc;
    } catch (e) {
      // Prevent orphaned encrypted file if DB commit fails.
      await fileVault.deleteBlob(blobId);
      rethrow;
    }
  }

  Future<void> updateDocumentMetadata(VaultDocument doc) async {
    await _db.update(
      'documents',
      {
        'title': doc.title.trim(),
        'category': doc.category.id,
        'document_date': doc.documentDate,
        'notes': doc.notes,
        'updated_at': _nowIso(),
      },
      where: 'id = ?',
      whereArgs: [doc.id],
    );
  }

  Future<void> deleteDocument(VaultDocument doc) async {
    await _db.delete('documents', where: 'id = ?', whereArgs: [doc.id]);
    await fileVault.deleteBlob(doc.blobId);
    await _touchProfile(doc.personId);
  }

  // ---------------------------------------------------------------------------
  // Emergency Contacts & Profile Links
  // ---------------------------------------------------------------------------
  Future<List<EmergencyContact>> getAllContacts() async {
    final rows = await _db.query(
      'emergency_contacts',
      orderBy: 'priority ASC, name ASC',
    );
    return rows.map(EmergencyContact.fromMap).toList();
  }

  Future<List<EmergencyContact>> getContactsForProfile(String personId) async {
    final rows = await _db.rawQuery(
      '''
      SELECT c.* FROM emergency_contacts c
      INNER JOIN profile_contact_links l ON l.contact_id = c.id
      WHERE l.person_id = ?
      ORDER BY l.is_primary DESC, l.priority ASC, c.priority ASC, c.name ASC
      ''',
      [personId],
    );
    return rows.map(EmergencyContact.fromMap).toList();
  }

  Future<List<String>> getLinkedPersonIdsForContact(String contactId) async {
    final rows = await _db.query(
      'profile_contact_links',
      columns: ['person_id'],
      where: 'contact_id = ?',
      whereArgs: [contactId],
    );
    return rows.map((r) => r['person_id']! as String).toList();
  }

  Future<void> saveContact(
    EmergencyContact contact, {
    List<String>? linkedPersonIds,
    bool isPrimary = false,
  }) async {
    await database.transaction((txn) async {
      await txn.insert(
        'emergency_contacts',
        contact.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (linkedPersonIds != null) {
        await txn.delete(
          'profile_contact_links',
          where: 'contact_id = ?',
          whereArgs: [contact.id],
        );
        for (final pid in linkedPersonIds) {
          await txn.insert('profile_contact_links', {
            'person_id': pid,
            'contact_id': contact.id,
            'is_primary': isPrimary ? 1 : 0,
            'priority': contact.priority,
          });
        }
      }
    });
  }

  Future<void> deleteContact(String id) async {
    await _db.delete('emergency_contacts', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------------------
  // Doctors & Profile Links
  // ---------------------------------------------------------------------------
  Future<List<Doctor>> getAllDoctors() async {
    final rows = await _db.query('doctors', orderBy: 'name ASC');
    return rows.map(Doctor.fromMap).toList();
  }

  Future<List<Doctor>> getDoctorsForProfile(String personId) async {
    final rows = await _db.rawQuery(
      '''
      SELECT d.* FROM doctors d
      INNER JOIN profile_doctor_links l ON l.doctor_id = d.id
      WHERE l.person_id = ?
      ORDER BY l.is_primary DESC, d.name ASC
      ''',
      [personId],
    );
    return rows.map(Doctor.fromMap).toList();
  }

  Future<Doctor?> getPrimaryDoctorForProfile(String personId) async {
    final rows = await _db.rawQuery(
      '''
      SELECT d.* FROM doctors d
      INNER JOIN profile_doctor_links l ON l.doctor_id = d.id
      WHERE l.person_id = ?
      ORDER BY l.is_primary DESC, d.name ASC
      LIMIT 1
      ''',
      [personId],
    );
    if (rows.isEmpty) return null;
    return Doctor.fromMap(rows.first);
  }

  Future<List<String>> getLinkedPersonIdsForDoctor(String doctorId) async {
    final rows = await _db.query(
      'profile_doctor_links',
      columns: ['person_id'],
      where: 'doctor_id = ?',
      whereArgs: [doctorId],
    );
    return rows.map((r) => r['person_id']! as String).toList();
  }

  Future<void> saveDoctor(
    Doctor doctor, {
    List<String>? linkedPersonIds,
    bool isPrimary = false,
  }) async {
    await database.transaction((txn) async {
      await txn.insert(
        'doctors',
        doctor.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (linkedPersonIds != null) {
        await txn.delete(
          'profile_doctor_links',
          where: 'doctor_id = ?',
          whereArgs: [doctor.id],
        );
        for (final pid in linkedPersonIds) {
          if (isPrimary) {
            await txn.update(
              'profile_doctor_links',
              {'is_primary': 0},
              where: 'person_id = ?',
              whereArgs: [pid],
            );
          }
          await txn.insert('profile_doctor_links', {
            'person_id': pid,
            'doctor_id': doctor.id,
            'is_primary': isPrimary ? 1 : 0,
          });
        }
      }
    });
  }

  Future<void> deleteDoctor(String id) async {
    await _db.delete('doctors', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------------------
  // Hospitals
  // ---------------------------------------------------------------------------
  Future<List<Hospital>> getHospitals() async {
    final rows = await _db.query('hospitals', orderBy: 'name ASC');
    return rows.map(Hospital.fromMap).toList();
  }

  Future<void> saveHospital(Hospital hospital) async {
    await _db.insert(
      'hospitals',
      hospital.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteHospital(String id) async {
    await _db.delete('hospitals', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------------------------------------------------------------------
  // Insurance Policies
  // ---------------------------------------------------------------------------
  Future<List<InsurancePolicy>> getInsurancePolicies({String? personId}) async {
    final rows = await _db.query(
      'insurance_policies',
      where: personId == null ? null : 'person_id = ?',
      whereArgs: personId == null ? null : [personId],
      orderBy: 'updated_at DESC',
    );
    return rows.map(InsurancePolicy.fromMap).toList();
  }

  Future<void> saveInsurancePolicy(InsurancePolicy policy) async {
    await _db.insert(
      'insurance_policies',
      policy.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await _touchProfile(policy.personId);
  }

  Future<void> deleteInsurancePolicy(String id, String personId) async {
    await _db.delete('insurance_policies', where: 'id = ?', whereArgs: [id]);
    await _touchProfile(personId);
  }

  // ---------------------------------------------------------------------------
  // Emergency Mode Projection (exact PRD order)
  // ---------------------------------------------------------------------------
  Future<EmergencySummary> getEmergencySummary(String personId) async {
    final profile = await getProfileById(personId);
    if (profile == null) {
      throw const AppFailure(
        code: FailureCode.notFound,
        message: 'Selected profile was not found.',
      );
    }
    final allergies = await getAllergies(personId);
    final conditions = await getConditions(personId);
    final meds = (await getMedications(
      personId,
    )).where((m) => m.isActive).toList();
    final events = await getMedicalEvents(personId);
    final primaryDoctor = await getPrimaryDoctorForProfile(personId);
    var contacts = await getContactsForProfile(personId);
    if (contacts.isEmpty) {
      // Fallback to household contacts if none explicitly linked yet.
      contacts = await getAllContacts();
    }
    final insurance = await getInsurancePolicies(personId: personId);
    final docs = (await getDocuments(personId: personId)).take(5).toList();
    final hospitals = await getHospitals();

    return EmergencySummary(
      profile: profile,
      allergies: allergies,
      conditions: conditions,
      activeMedications: meds,
      events: events,
      primaryDoctor: primaryDoctor,
      emergencyContacts: contacts,
      insurancePolicies: insurance,
      recentDocuments: docs,
      savedHospitals: hospitals,
    );
  }

  // ---------------------------------------------------------------------------
  // Global Offline Search
  // ---------------------------------------------------------------------------
  Future<List<SearchHit>> searchAll(String rawQuery) async {
    final q = rawQuery.trim();
    if (q.isEmpty) return [];
    final like = '%$q%';
    final hits = <SearchHit>[];

    final people = await _db.query(
      'person_profiles',
      where:
          'archived = 0 AND (name LIKE ? OR relationship LIKE ? OR blood_group LIKE ?)',
      whereArgs: [like, like, like],
      limit: 20,
    );
    for (final p in people) {
      hits.add(
        SearchHit(
          type: SearchHitType.person,
          id: p['id']! as String,
          title: p['name']! as String,
          subtitle: (p['blood_group'] as String?) ?? 'Unknown / Not tested',
          personId: p['id']! as String,
        ),
      );
    }

    final docs = await _db.query(
      'documents',
      where: 'title LIKE ? OR category LIKE ? OR notes LIKE ?',
      whereArgs: [like, like, like],
      limit: 30,
    );
    for (final d in docs) {
      final cat = DocumentCategory.fromId(d['category'] as String?);
      hits.add(
        SearchHit(
          type: SearchHitType.document,
          id: d['id']! as String,
          title: d['title']! as String,
          subtitle:
              '${cat.label} • ${(d['file_extension'] as String? ?? '').toUpperCase()}',
          personId: d['person_id'] as String?,
        ),
      );
    }

    final doctors = await _db.query(
      'doctors',
      where: 'name LIKE ? OR specialty LIKE ? OR clinic LIKE ?',
      whereArgs: [like, like, like],
      limit: 20,
    );
    for (final d in doctors) {
      hits.add(
        SearchHit(
          type: SearchHitType.doctor,
          id: d['id']! as String,
          title: d['name']! as String,
          subtitle:
              (d['specialty'] as String?) ??
              (d['clinic'] as String?) ??
              'Doctor',
        ),
      );
    }

    final hospitals = await _db.query(
      'hospitals',
      where:
          'name LIKE ? OR area LIKE ? OR address LIKE ? OR facilities LIKE ?',
      whereArgs: [like, like, like, like],
      limit: 20,
    );
    for (final h in hospitals) {
      hits.add(
        SearchHit(
          type: SearchHitType.hospital,
          id: h['id']! as String,
          title: h['name']! as String,
          subtitle:
              (h['area'] as String?) ?? (h['address'] as String?) ?? 'Hospital',
        ),
      );
    }

    final contacts = await _db.query(
      'emergency_contacts',
      where: 'name LIKE ? OR relationship_type LIKE ? OR phone LIKE ?',
      whereArgs: [like, like, like],
      limit: 20,
    );
    for (final c in contacts) {
      hits.add(
        SearchHit(
          type: SearchHitType.contact,
          id: c['id']! as String,
          title: c['name']! as String,
          subtitle: c['phone']! as String,
        ),
      );
    }

    return hits;
  }

  // ---------------------------------------------------------------------------
  // Full Local Data Wipe
  // ---------------------------------------------------------------------------
  Future<void> clearAllDatabaseTables() async {
    await database.transaction((txn) async {
      await txn.delete('profile_contact_links');
      await txn.delete('profile_doctor_links');
      await txn.delete('insurance_policies');
      await txn.delete('medical_events');
      await txn.delete('medications');
      await txn.delete('allergies');
      await txn.delete('medical_conditions');
      await txn.delete('documents');
      await txn.delete('emergency_contacts');
      await txn.delete('doctors');
      await txn.delete('hospitals');
      await txn.delete('person_profiles');
      await txn.delete('app_settings');
      await txn.insert('app_settings', const AppSettings().toMap());
    });
    await fileVault.deleteAllFiles();
  }
}
