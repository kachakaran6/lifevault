# FASTLANE — Android release automation
## Preconditions
- Confirm application ID exactly `com.samyukt.lifefvault`.
- Confirm owner-controlled Play Console app and release permissions.
- Signing keystore and Play service-account JSON remain outside Git.
- Version code must monotonically increase.
- Validate privacy policy, store listing, data safety declarations and legal review before production.

## Suggested lane responsibilities
- `test`: format/analyze/tests.
- `android_build`: build release AAB using protected signing configuration.
- `internal`: upload to internal testing only after explicit approval.
- `closed`: upload to closed testing only after explicit approval.
- `production`: production upload/promotion only with explicit release-owner approval and checklist sign-off.

## Example Fastfile skeleton
```ruby
default_platform(:android)

platform :android do
  desc "Run static analysis and tests"
  lane :test do
    sh("dart format --output=none --set-exit-if-changed .")
    sh("flutter analyze")
    sh("flutter test")
  end

  desc "Build signed Android App Bundle"
  lane :android_build do
    sh("flutter build appbundle --release")
  end

  desc "Upload to internal testing — requires owner approval"
  lane :internal do
    android_build
    upload_to_play_store(
      track: "internal",
      aab: "../build/app/outputs/bundle/release/app-release.aab"
    )
  end
end
```
This is a template, not a verified configuration. Adapt paths and credential configuration to the actual repo and installed Fastlane version. Do not add production lane execution to unattended agent loops.

## Release verification
Run `bundle exec fastlane test`; build and install AAB-derived APK/test artefact as appropriate; inspect signing certificate; verify application ID/version; check permissions and network security; upload only after owner approval. Record exact command/output in release notes without exposing credentials.
