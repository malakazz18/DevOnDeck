# DevOnDeck mobile

Flutter developer workspace for Android and iOS. The app uses the same Spring Boot API and PostgreSQL data as the web app. It runs independently of React and other Flutter screens.

## Run on an Android emulator

1. Start PostgreSQL and the current **Dev-Web** backend on port 8080 with JDK 25. From the backend folder, run `.\mvnw.cmd spring-boot:run` or start `BackendApplication` in IntelliJ. The older backend in the initial Mobile branch lacks the workspace and messaging endpoints.
2. Open this folder in VS Code or Android Studio. Use Flutter 3.47.7 or a compatible SDK, then start an Android emulator.
3. From this folder run the following commands. The first Android build needs access to the Gradle, Google, Maven and Flutter repositories.

```powershell
flutter pub get
flutter devices
flutter run
```

If Flutter is missing from your Windows PATH, set it for this PowerShell session using the local SDK installation.

```powershell
$env:Path = "$HOME\develop\flutter_windows_3.47.7-stable\flutter\bin;$env:Path"
```

The app opens on Sign Up for developers and recruiters. Registration does not start a session. Development data belongs to the database on the backend machine. No account credentials are embedded in the app.

## Server address

| Target | API base |
| --- | --- |
| Android emulator | `http://10.0.2.2:8080/api` |
| iOS simulator on the backend Mac | `http://127.0.0.1:8080/api` |
| Physical device | Pass the server URL including `/api` |

For a physical device use an accessible API host. For example, on a trusted development network, replace the address below with the backend computer's LAN address.

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8080/api
```

Android allows local HTTP in debug builds only. Use HTTPS for a deployed server. iOS requires Xcode on macOS.

## Developer flow

- **Home** shows profile completion, views, jobs, applications, interviews, messages and activity returned by the API.
- **People** searches developer names, job titles and skills. Opening a person loads their signed-in profile.
- **Inbox** shows recruiters and conversation previews. An open inbox or conversation refreshes every four seconds while active. Messages are limited to 2,000 characters.
- **My CV** accepts a PDF up to 5 MB. Uploading replaces the stored PDF immediately. Text extraction suggests missing profile fields from English or French headings. Review the draft before saving. Image-only PDFs need a text layer. Edit the structured CV separately to maintain work, education, project and certificate entries.
- **Profile** supports creation, editing, a square photo, up to five featured languages, other skills and work experience. Deleting a profile requires confirmation.
- **Sign out** closes the Spring session. The session is kept in memory only.

## Team integration

After authentication, pass the developer session to `DevOnDeck(session: (api: api, user: user))` for built-in logout and session expiry handling. Alternatively, a shared router can mount `DeveloperWorkspace(api: api, user: user, onSignOut: logout)` with the same authenticated `Api` instance. The parent owns logout, expiration and disposal. The app uses the Spring session cookie and requests a CSRF token before writes.

The Android and iOS file pickers use the `devondeck/documents` platform channel. Neither picker needs broad storage access.

## Check the app

```powershell
flutter analyze
flutter test
```

The automated tests use fictional in-memory responses and a simulated file picker. On a device, also select a real photo, import a text-based PDF, and verify the profile on the web app. No real messages are sent by the tests.
