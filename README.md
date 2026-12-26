# MyDoctor

A Flutter app for booking clinic appointments. Patients browse services and doctors, pick an available day and time slot, book, and follow their bookings and the clinic's live queue.

![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter&logoColor=white)
![State](https://img.shields.io/badge/State-GetX-8A2BE2)
![API](https://img.shields.io/badge/Backend-REST%20API-0B5D45)
![i18n](https://img.shields.io/badge/Locales-AR%20%7C%20EN-F59E0B)

## Features

- **Sign up and log in** with a saved session.
- **Home and catalog:** service categories, services and medical staff, each with a details screen.
- **Booking:** choose an available day, then a free time slot, apply a coupon, and confirm.
- **My bookings:** list and details of every booking, including the QR code the server issues for it.
- **Waitlist** when no slot is free.
- **Live queue:** take a ticket and follow your turn; the screen refreshes automatically.
- **Reviews** for the clinic and for each service.
- **Notifications** with "mark all as read".
- **Profile** view and editing.
- Arabic and English.

## Tech stack

| Package | Purpose |
|---|---|
| `get` | State management, navigation, dependency injection |
| `http` | REST API calls |
| `get_storage` | Local session storage |
| `flutter_screenutil` | Responsive sizing |
| `cached_network_image` | Network images |
| `intl`, `flutter_localizations` | Dates and localization |
| `url_launcher` | Opening links and phone numbers |

## Project structure

```text
lib/
├── api/              # API client and endpoint settings
├── getx_controller/  # auth, booking, catalog and home controllers
├── models/           # data models
├── preferences/      # local session storage
├── screen/           # auth, home, booking, live queue, reviews, notifications, profile
├── utils/            # colors and helpers
└── widget/           # shared widgets
```

## Getting started

```bash
flutter pub get
flutter run
```

The API base URL and clinic slug are set in `lib/api/api_settings.dart`.
