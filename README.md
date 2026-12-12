# Shop Management (Flutter)

A standalone, offline-first Android shop deposit/customer manager. It uses its own SQLite database named `shop_management.db` and creates a permanent store identity on first launch.

## Included
- First-launch store setup (required store name, optional proprietor name; store name and ID are immutable).
- Dashboard with customer/area counts, original total due, collected total, remaining due, fully paid customers and collection progress.
- Deposit entry with customer selection, inline customer creation, remarks, timestamp, newest-first history and voiding (voided rows are retained).
- Customer add/edit/search with required area and original due, optional father/mobile/comment, remaining balance and deposit history.
- Area add/edit.
- Full PDF and Excel reports with summary, customer due balances and deposit transactions.
- ZIP backup/restore including the SQLite database and store profile picture.
- Store profile picture selection from the phone gallery.
- Bangla/English setting and green-white default light / neon-green dark themes, persisted locally.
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

The GitHub Actions workflow downloads the Bengali font, performs these steps and uploads `app-release.apk` as an artifact. The bundled Noto Sans Bengali font is used by PDF export when available; the export service falls back to a standard PDF font if the asset cannot be loaded.

## Data

All business records are scoped to the permanent store ID. Customer records are not hard-deleted from the UI; deposit voiding is an auditable soft-void. The app is local/offline and does not upload customer or financial data to a server.

## Current scope

This release implements the core customer, area, deposit, dashboard, settings and report workflows. It does not include cloud sync, customer deletion/archive, or date-filter controls for reports. Backups are manual and should be stored somewhere safe outside the phone.


## Due calculation

Each customer has an original `total_due_paisa`. Active deposits are deducted from that amount. The remaining balance is original due minus non-voided deposits. Payments greater than a customer's remaining due are rejected. Existing version-1 databases are migrated to version 2; existing customers receive an original due of zero because the old database did not store original dues. Set their correct original due by editing each customer after upgrading.
