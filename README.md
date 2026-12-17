# Bambike Go – Intramuros

A photo-led Flutter prototype for checking Bambike availability, reserving a bike, and browsing Intramuros stops. Rider and staff accounts see separate app areas.

## What it does

- Provides Rider and Staff account creation and sign-in flows.
- Seeds a staff demo account on startup: `staff@gmail.com` / `Staff2026` (select **Staff** on sign-in).
- Shows bikes that are available, reserved, out on a ride, or in maintenance.
- Lets a rider reserve an available bike, cancel their own reservation, and view it under My rides.
- Gives riders photo cards for Fort Santiago, Plaza San Luis, Casa Manila, and Puerta Real.
- Gives staff tools to add, edit, and remove bikes; check bikes out; record returns; and mark bikes for maintenance.
- Saves demo profiles, bike data, and recent activity on the current device with `shared_preferences`.
- Includes sample inventory on first launch.

Rates and sample rider names are demonstration data. Update them to match Bambike's approved inventory and rates before any operational use. Data is stored only on the current device; multiple phones do not sync. The seeded staff account and Rider/Staff role selector are for class demonstration only. This is not production authentication: do not enter a password you use elsewhere. A real station-wide deployment needs a shared backend, trusted staff account setup, and live inventory updates.

## Run in Visual Studio Code

1. Install Flutter and the Flutter/Dart extensions in Visual Studio Code.
2. Open this folder (`bambike_tracker`) in VS Code.
3. In the integrated terminal, run:

   ```powershell
   flutter pub get
   flutter run
   ```

4. Select an Android emulator or connected Android phone in the VS Code device picker. On the sign-in screen, create a Rider or Staff demo account. To preview in a browser, run `flutter run -d chrome`.

An Android SDK/emulator was not available in the environment used to prepare this project, so an APK has not been produced. No API keys are required.

## Project structure

```text
lib/main.dart                 App UI, role-specific screens, bike store, and rental flows
lib/auth.dart                 Local demo account creation and sign-in
android/                      Android runner project
web/                          Flutter web runner
assets/images/                Supplied Bambike and labeled Intramuros photos
pubspec.yaml                  Flutter dependencies and asset declarations
pubspec.lock                  Resolved dependency versions
docs/                         Final project documentation draft
```

## Submission setup

Before submission, add your student name and course section to the documentation, create and link the high-fidelity Figma file, publish the full project to a GitHub repository, and insert actual screenshots of every major page from the running app in each marked screenshot area. The documentation draft follows the supplied template's section order and naming convention.
