# Shop Management (Flutter)

A standalone, offline-first Android shop deposit/customer manager. It uses its own SQLite database named `shop_management.db` and creates a permanent store identity on first launch.

## Included
- First-launch store setup (required store name, optional proprietor name; store name and ID are immutable).
- Dashboard with customer count, today's deposits, total deposits and transaction count.
- Deposit entry with customer selection, inline customer creation, remarks, timestamp, newest-first history and voiding (voided rows are retained).
- Customer add/edit/search, profile details and individual deposit history.
- Area add/edit.
- Deposit report with PDF and Excel export/share.
- Bangla/English setting and light/dark themes, persisted locally.
- SQLite persistence, foreign-key relationships and no cascade deletion of financial records.

## Build APK

Requires Flutter stable and Android SDK. On a machine with Flutter installed:

```sh
flutter create . --platforms=android --project-name shop_management
curl -L --fail 'https://raw.githubusercontent.com/google/fonts/main/ofl/notosansbengali/NotoSansBengali%5Bwght%5D.ttf' -o assets/fonts/NotoSansBengali.ttf
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter build apk --release
```

The GitHub Actions workflow performs these steps and uploads `app-release.apk` as an artifact. The bundled Noto Sans Bengali font is used by PDF export when available; the export service falls back to a standard PDF font if the asset cannot be loaded.

## Data

All business records are scoped to the permanent store ID. Customer records are not hard-deleted from the UI; deposit voiding is an auditable soft-void. The app is local/offline and does not upload customer or financial data to a server.

## Current scope

This release implements the core customer, area, deposit, dashboard, settings and report workflows. It does not yet include cloud sync, automated backup/restore, customer deletion/archive, or date-filter controls for reports.
