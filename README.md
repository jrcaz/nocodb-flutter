# NocoDB Flutter

A Flutter application that connects to [NocoDB](https://nocodb.com/) via its REST API, with full CRUD support for browsing, creating, editing, and deleting records.

## Features

- 🔗 **Configurable Connection** — Enter your NocoDB URL and API token
- 📊 **Table Discovery** — Automatically lists all tables in your project
- 📋 **Record Browsing** — Paginated list with search
- ✏️ **Create & Edit Records** — Dynamic forms that adapt to column types (text, number, date, select, boolean)
- 🗑️ **Delete Records** — With confirmation dialog
- 🔒 **Secure Storage** — API tokens stored in `flutter_secure_storage` on mobile, `shared_preferences` on web
- 🎨 **Material 3** — Modern theming with dynamic colors and dark mode support
- 📱 **Cross-Platform** — Android, iOS, and Web

## Getting Started

### Prerequisites

- Flutter 3.x (Dart 3.x)
- A running NocoDB instance with API access

### Setup

```bash
# Clone or copy this project
cd nocodb_flutter

# Get dependencies
flutter pub get

# Run on your preferred platform
flutter run
```

### Configuration

On first launch, you'll see the connection screen. Enter:

1. **NocoDB URL** — The base URL of your NocoDB instance (e.g., `https://app.nocodb.com`)
2. **API Token** — Your xc-token from NocoDB → Project Settings → API Tokens
3. **Base/Project ID** (optional) — If you know your project ID, enter it; otherwise it'll be auto-detected

### API Token

To get your API token:
1. Open your NocoDB project
2. Go to **Project Settings** → **API Tokens**
3. Create a new token or copy an existing one

## Project Structure

```
lib/
├── main.dart                    # App entry point with Provider setup
├── models/
│   └── nocodb_models.dart       # Data models (Table, Column, Record, etc.)
├── services/
│   ├── config_service.dart      # Connection config persistence
│   └── nocodb_api_service.dart  # NocoDB v2 REST API client
├── screens/
│   ├── config_screen.dart       # Connection setup UI
│   ├── table_list_screen.dart   # Browse tables in your project
│   ├── record_list_screen.dart  # Browse records with pagination & search
│   └── record_form_screen.dart  # Create/Edit record with dynamic form
└── widgets/                     # Reusable widgets (extensible)
```

## NocoDB API Endpoints Used

| Action | Endpoint |
|--------|----------|
| List bases | `GET /api/v2/meta/bases` |
| List tables | `GET /api/v2/meta/bases/{baseId}/tables` |
| List records | `GET /api/v2/tables/{tableId}/records` |
| Create record | `POST /api/v2/tables/{tableId}/records` |
| Update record | `PATCH /api/v2/tables/{tableId}/records` |
| Delete record | `DELETE /api/v2/tables/{tableId}/records` |

Authentication is via the `xc-token` header.

## Building for Release

```bash
# Android APK
flutter build apk

# iOS (requires macOS + Xcode)
flutter build ios

# Web
flutter build web
```

## License

MIT