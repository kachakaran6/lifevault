/// Centralised, localisation-ready UI copy for LifeVault user journey.
/// Plain, friendly English without medical jargon.
abstract final class AppStrings {
  // Onboarding (4 pages)
  static const String skip = 'Skip';
  static const String next = 'Next';
  static const String getStarted = 'Get started';

  static const String onboard1Title =
      'Your medical details, ready in an emergency.';
  static const String onboard1Subtitle =
      'Stored encrypted on your device. Works completely offline.';

  static const String onboard2Title = 'What you can store';
  static const String onboard2Subtitle =
      'Keep everything organised for yourself and your family.';

  static const List<({String title, String desc})> onboard2Items = [
    (title: 'People & family', desc: 'Separate profiles for each person.'),
    (title: 'Documents', desc: 'Reports, prescriptions, and scans.'),
    (title: 'Emergency contacts', desc: 'Family or friends to call fast.'),
    (title: 'Doctors', desc: 'Your treating doctors and clinics.'),
    (title: 'Hospitals', desc: 'Preferred hospitals saved offline.'),
    (title: 'Insurance', desc: 'Policy numbers and claim helplines.'),
  ];

  static const String onboard3Title = 'Emergency Mode';
  static const String onboard3Subtitle =
      'One tap shows blood group, allergies, medicines, and contacts to a helper or doctor.';

  static const String onboard4Title = 'Good to know';
  static const String doTitle = 'DO';
  static const List<String> doBullets = [
    'Add at least one profile and one emergency contact.',
    'Create an encrypted backup and keep the passphrase in a separate safe place.',
    'Keep information up to date.',
    'Turn on PIN lock in Settings.',
  ];

  static const String dontTitle = "DON'T";
  static const List<String> dontBullets = [
    'Don’t rely on this app instead of calling emergency services (112 in India).',
    'Don’t share your backup passphrase.',
    'Don’t enter medical details you are unsure about.',
    'This app does not diagnose or recommend treatment.',
  ];

  // Home checklist & reminders
  static const String checklistTitle = 'Getting started';
  static const String checklistDismiss = 'Dismiss';
  static const String reminderNoBackup = 'No backup yet';
  static const String reminderPinOff = 'PIN lock is off';

  // One-time Emergency Mode tip
  static const String emergencyTipTitle = 'Before you open Emergency Mode';
  static const String emergencyTipBody =
      "Hand your phone to a helper if you can't speak. They can see only the emergency details.";
  static const String emergencyTipCta = 'Open Emergency Mode';

  // Backup confirmation reminder
  static const String backupPassphraseTitle = 'Keep your passphrase safe';
  static const String backupPassphraseBody =
      'Your backup is encrypted with the passphrase you choose. '
      'LifeVault never saves it—if you forget it, the backup cannot be opened.';
  static const String backupPassphraseContinue = 'I understand, continue';

  // Inline field helpers
  static const String helpBloodGroup =
      'Pick "Unknown / Not tested" if you are not sure. Never guess.';
  static const String helpAllergy =
      'Add only known allergies. Leave unconfirmed if unsure.';
  static const String helpEmergencyContact =
      'Choose someone who usually answers quickly.';

  // Contextual help ("?" button) per screen
  static const ({String what, String add, String dont}) helpHome = (
    what: 'Your offline medical emergency folder.',
    add: 'Add a profile for yourself and family, then create a backup.',
    dont: 'Don’t wait for an emergency to enter allergies or contacts.',
  );

  static const ({String what, String add, String dont}) helpProfiles = (
    what: 'Separate medical folders for each family member.',
    add: 'Add name, blood group, allergies, conditions, and medicines.',
    dont: 'Don’t add another adult’s records without their permission.',
  );

  static const ({String what, String add, String dont}) helpDocuments = (
    what: 'An encrypted folder on your phone for medical PDFs and photos.',
    add:
        'Start with your latest prescription, lab report, or discharge summary.',
    dont: 'Don’t rely on files staying in WhatsApp or Downloads.',
  );

  static const ({String what, String add, String dont}) helpContacts = (
    what: 'People who should be called or messaged in an emergency.',
    add: 'Add at least one trusted family member or neighbour.',
    dont: 'Don’t forget to check that the phone number is correct.',
  );

  static const ({String what, String add, String dont}) helpDoctors = (
    what: 'Your regular or specialist doctors and their clinic numbers.',
    add: 'Add your family doctor first and mark them as primary.',
    dont: 'Don’t assume a doctor is on duty without calling first.',
  );

  static const ({String what, String add, String dont}) helpHospitals = (
    what: 'Your preferred hospitals saved for offline viewing.',
    add: 'Add the nearest trusted hospital and its emergency phone.',
    dont: 'Don’t expect live bed availability or live traffic offline.',
  );

  static const ({String what, String add, String dont}) helpInsurance = (
    what: 'Health insurance policy details and cashless helplines.',
    add: 'Add your insurer name, policy number, and helpline.',
    dont: 'Don’t assume a hospital is in-network without calling the helpline.',
  );

  static const ({String what, String add, String dont}) helpBackup = (
    what: 'An encrypted file copy of all your profiles and documents.',
    add: 'Save the backup file to another safe place and note the passphrase.',
    dont: 'Don’t store your passphrase in the same folder as the backup.',
  );

  static const ({String what, String add, String dont}) helpSettings = (
    what: 'Theme, PIN lock, screen privacy, backup, and help.',
    add: 'Turn on PIN lock if others sometimes use your unlocked phone.',
    dont: 'Don’t forget your PIN—there is no online account to reset it.',
  );
}
