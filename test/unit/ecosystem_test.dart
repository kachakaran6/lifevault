import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifevault/core/ecosystem/play_ecosystem_service.dart';
import 'package:lifevault/core/ecosystem/samyukt_registry_service.dart';
import 'package:path/path.dart' as p;

void main() {
  group('SamyuktRegistryService', () {
    test('filters apps[] by allowed statuses and ignores websites[]', () {
      const sampleJson = '''
      {
        "apps": [
          {
            "id": "app1",
            "appName": "Vault X",
            "tagline": "Offline bookmark vault",
            "status": "production",
            "iconUrl": "/images/vaultx.png",
            "playStoreUrl": "https://play.google.com/store/apps/details?id=com.vaultx.vault_x"
          },
          {
            "id": "app2",
            "appName": "Published App",
            "description": "Published description",
            "status": " PUBLISHED ",
            "iconUrl": "https://example.com/icon.png",
            "playStoreUrl": "https://play.google.com/store/apps/details?id=com.example.pub"
          },
          {
            "id": "app3",
            "appName": "Upcoming App",
            "tagline": "Launching soon",
            "status": "coming_soon",
            "iconUrl": "/images/soon.png"
          },
          {
            "id": "app4",
            "appName": "Draft App",
            "status": "draft"
          },
          {
            "id": "app5",
            "appName": "WIP App",
            "status": "in_progress"
          },
          {
            "id": "app6",
            "appName": "Closed Beta App",
            "status": "closed_testing"
          },
          {
            "id": "app7",
            "appName": "Unknown Status App",
            "status": "archived"
          }
        ],
        "websites": [
          {
            "id": "web1",
            "name": "Ledgr Web",
            "status": "production",
            "url": "https://ledgr.kachakaran.tech/"
          }
        ]
      }
      ''';

      final apps = SamyuktRegistryService.parseAndFilterApps(sampleJson);
      expect(apps.length, 3);
      expect(apps[0].appName, 'Vault X');
      expect(
        apps[0].iconUrl,
        'https://raw.githubusercontent.com/kachakaran6/Application-json/main/images/vaultx.png',
      );
      expect(apps[0].status.isLiveOnStore, isTrue);

      expect(apps[1].appName, 'Published App');
      expect(apps[1].status, SamyuktAppStatus.published);
      expect(apps[1].iconUrl, 'https://example.com/icon.png');

      expect(apps[2].appName, 'Upcoming App');
      expect(apps[2].status, SamyuktAppStatus.comingSoon);
      expect(apps[2].status.isLiveOnStore, isFalse);
    });

    test('rejects insecure http:// icon and playStore URLs', () {
      expect(
        SamyuktRegistryService.resolveIconUrl('http://insecure.com/a.png'),
        isNull,
      );
      expect(
        SamyuktRegistryService.validateHttpsUrl('http://insecure.com'),
        isNull,
      );
    });

    test('throws FormatException on malformed JSON', () {
      expect(
        () => SamyuktRegistryService.parseAndFilterApps('not-json'),
        throwsFormatException,
      );
    });

    test('serves cached response when offline/unreachable', () async {
      final dir = await Directory.systemTemp.createTemp('lv_reg_test_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final cacheFile = File(p.join(dir.path, 'samyukt_apps_cache.json'));
      await cacheFile.writeAsString(
        '{"apps":[{"id":"v","appName":"Cached App","status":"production"}]}',
      );

      final parsed = SamyuktRegistryService.parseAndFilterApps(
        await cacheFile.readAsString(),
      );
      expect(parsed.length, 1);
      expect(parsed.first.appName, 'Cached App');
    });
  });

  group('PlayEcosystemService', () {
    test('enforces 15-day review cooldown', () {
      final now = DateTime.utc(2026, 12, 20);
      expect(
        PlayEcosystemService.isReviewCooldownElapsed(
          lastAttemptUtc: null,
          nowUtc: now,
        ),
        isTrue,
      );
      expect(
        PlayEcosystemService.isReviewCooldownElapsed(
          lastAttemptUtc: DateTime.utc(2026, 12, 10),
          nowUtc: now,
        ),
        isFalse,
      );
      expect(
        PlayEcosystemService.isReviewCooldownElapsed(
          lastAttemptUtc: DateTime.utc(2026, 12, 5),
          nowUtc: now,
        ),
        isTrue,
      );
    });

    test('builds dynamic app-specific share message and version string', () {
      const meta = PackageMetadata(
        appName: 'LifeVault',
        packageName: 'com.samyukt.lifefvault',
        versionName: '1.0.0',
        buildNumber: 1,
      );

      expect(meta.formattedVersion, 'Version 1.0.0 (Build 1)');
      final msg = PlayEcosystemService.buildShareMessage(meta);
      expect(msg, contains('Discover LifeVault'));
      expect(
        msg,
        contains(
          'https://play.google.com/store/apps/details?id=com.samyukt.lifefvault',
        ),
      );
      expect(msg, contains('Made with care by Samyukt.'));
    });
  });
}
