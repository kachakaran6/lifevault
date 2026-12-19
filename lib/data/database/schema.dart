/// Versioned SQL schema for LifeVault encrypted SQLite database (ADR-002).
/// Never modify existing v1 statements after release; add versioned migrations.
abstract final class DatabaseSchema {
  static const List<String> createV1Statements = [
    '''
    CREATE TABLE app_settings (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      onboarding_completed INTEGER NOT NULL DEFAULT 0,
      app_lock_enabled INTEGER NOT NULL DEFAULT 0,
      biometric_enabled INTEGER NOT NULL DEFAULT 0,
      lock_timeout_seconds INTEGER NOT NULL DEFAULT 60,
      secure_screen_enabled INTEGER NOT NULL DEFAULT 0,
      theme_mode TEXT NOT NULL DEFAULT 'system',
      accent_id TEXT NOT NULL DEFAULT 'ocean',
      language_code TEXT NOT NULL DEFAULT 'en',
      last_backup_at TEXT,
      last_backup_size_bytes INTEGER
    )
    ''',
    '''
    INSERT INTO app_settings (id) VALUES (1)
    ''',
    '''
    CREATE TABLE person_profiles (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      photo_doc_id TEXT,
      dob TEXT,
      approximate_age INTEGER,
      gender TEXT,
      blood_group TEXT NOT NULL DEFAULT 'Unknown / Not tested',
      blood_group_confirmed INTEGER NOT NULL DEFAULT 0,
      height_cm REAL,
      weight_kg REAL,
      vitals_updated_at TEXT,
      address TEXT,
      relationship TEXT,
      notes TEXT,
      allergy_status TEXT NOT NULL DEFAULT 'unknown',
      archived INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE doctors (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      specialty TEXT,
      clinic TEXT,
      phone TEXT,
      alternate_phone TEXT,
      address TEXT,
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE hospitals (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      address TEXT,
      area TEXT,
      phone TEXT,
      emergency_phone TEXT,
      facilities TEXT,
      latitude REAL,
      longitude REAL,
      notes TEXT,
      last_verified_at TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE emergency_contacts (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      relationship_type TEXT,
      phone TEXT NOT NULL,
      alternate_phone TEXT,
      address TEXT,
      notes TEXT,
      priority INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE documents (
      id TEXT PRIMARY KEY,
      person_id TEXT NOT NULL,
      title TEXT NOT NULL,
      category TEXT NOT NULL DEFAULT 'other',
      blob_id TEXT NOT NULL,
      mime_type TEXT NOT NULL,
      file_extension TEXT NOT NULL,
      size_bytes INTEGER NOT NULL,
      document_date TEXT,
      imported_at TEXT NOT NULL,
      notes TEXT,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (person_id) REFERENCES person_profiles(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE medical_conditions (
      id TEXT PRIMARY KEY,
      person_id TEXT NOT NULL,
      name TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'current',
      diagnosed_date TEXT,
      is_approximate_date INTEGER NOT NULL DEFAULT 0,
      doctor_id TEXT,
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (person_id) REFERENCES person_profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE SET NULL
    )
    ''',
    '''
    CREATE TABLE allergies (
      id TEXT PRIMARY KEY,
      person_id TEXT NOT NULL,
      substance TEXT NOT NULL,
      reaction TEXT,
      severity TEXT NOT NULL DEFAULT 'unknown',
      notes TEXT,
      confirmed INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (person_id) REFERENCES person_profiles(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE medications (
      id TEXT PRIMARY KEY,
      person_id TEXT NOT NULL,
      name TEXT NOT NULL,
      strength TEXT,
      dose TEXT,
      route TEXT,
      frequency TEXT,
      purpose TEXT,
      start_date TEXT,
      end_date TEXT,
      is_active INTEGER NOT NULL DEFAULT 1,
      prescriber TEXT,
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (person_id) REFERENCES person_profiles(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE medical_events (
      id TEXT PRIMARY KEY,
      person_id TEXT NOT NULL,
      event_type TEXT NOT NULL DEFAULT 'note',
      title TEXT NOT NULL,
      event_date TEXT,
      is_approximate_date INTEGER NOT NULL DEFAULT 0,
      provider TEXT,
      notes TEXT,
      linked_document_id TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (person_id) REFERENCES person_profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (linked_document_id) REFERENCES documents(id) ON DELETE SET NULL
    )
    ''',
    '''
    CREATE TABLE insurance_policies (
      id TEXT PRIMARY KEY,
      person_id TEXT NOT NULL,
      provider TEXT NOT NULL,
      policyholder TEXT,
      policy_number TEXT,
      coverage_amount TEXT,
      start_date TEXT,
      expiry_date TEXT,
      tpa TEXT,
      helpline_phone TEXT,
      cashless_helpline TEXT,
      document_id TEXT,
      notes TEXT,
      last_verified_at TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (person_id) REFERENCES person_profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (document_id) REFERENCES documents(id) ON DELETE SET NULL
    )
    ''',
    '''
    CREATE TABLE profile_contact_links (
      person_id TEXT NOT NULL,
      contact_id TEXT NOT NULL,
      is_primary INTEGER NOT NULL DEFAULT 0,
      priority INTEGER NOT NULL DEFAULT 1,
      PRIMARY KEY (person_id, contact_id),
      FOREIGN KEY (person_id) REFERENCES person_profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (contact_id) REFERENCES emergency_contacts(id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE profile_doctor_links (
      person_id TEXT NOT NULL,
      doctor_id TEXT NOT NULL,
      is_primary INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (person_id, doctor_id),
      FOREIGN KEY (person_id) REFERENCES person_profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (doctor_id) REFERENCES doctors(id) ON DELETE CASCADE
    )
    ''',
    // Local search & lookup indexes
    'CREATE INDEX idx_conditions_person ON medical_conditions(person_id)',
    'CREATE INDEX idx_allergies_person ON allergies(person_id)',
    'CREATE INDEX idx_medications_person ON medications(person_id)',
    'CREATE INDEX idx_events_person ON medical_events(person_id)',
    'CREATE INDEX idx_documents_person_cat ON documents(person_id, category)',
    'CREATE INDEX idx_insurance_person ON insurance_policies(person_id)',
    'CREATE INDEX idx_profiles_name ON person_profiles(name)',
    'CREATE INDEX idx_doctors_name ON doctors(name)',
    'CREATE INDEX idx_hospitals_name ON hospitals(name)',
    'CREATE INDEX idx_contacts_name ON emergency_contacts(name)',
  ];
}
