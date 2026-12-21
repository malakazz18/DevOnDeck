# DevOnDeck

DevOnDeck helps developers find jobs that fit their skills and helps recruiters find candidates. Developers can build a profile, import a CV, compare their skills with an offer and apply. Recruiters can review applications and message candidates directly.

The React website and Flutter app use the same Spring Boot API and PostgreSQL database. A developer can apply on the website and see the updated application count in the mobile app after refreshing the dashboard.
<img width="1800" height="1125" alt="image" src="https://github.com/user-attachments/assets/74007307-fd47-49a2-b0b8-7ea3654d5bef" />


[Features](#features) · [Local setup](#local-setup) · [Try a complete workflow](#try-a-complete-workflow) · [Matching](#how-matching-works) · [API](#api-overview) · [Tests](#tests) · [Troubleshooting](#troubleshooting)

## Features

| Role | What you can do |
| --- | --- |
| Visitor | Browse job offers, search developer profiles and create a developer or recruiter account. |
| Developer | Edit a profile, highlight up to five programming languages, add frameworks and libraries, manage a CV, explore organizations, apply for jobs and message other users. |
| Recruiter | Manage a company profile, publish and edit offers, search developers by skill, review applications, download CVs and contact candidates. |
| Administrator | Review platform statistics on the web dashboard, manage complaints, update their status and reply to users. |

Developers and recruiters can submit complaints and receive in-app notifications. The **My applications** page on the web shows individual submissions. The mobile developer dashboard shows the total and accepted counts. Mobile administrators have access to complaint management.

## Architecture
| Branch | Directory | Contents |
| --- | --- | --- |
| [Dev-Web](https://github.com/nourbouzayeni/DevOnDeck/tree/Dev-Web) | [frontend/](frontend/) | React 19, React Router, Vite and CSS |
| [Dev-Web](https://github.com/nourbouzayeni/DevOnDeck/tree/Dev-Web) | [backend/](backend/) | Java 25, Spring Boot 4, Spring Security, JPA and Maven Wrapper |
| [Mobile](https://github.com/nourbouzayeni/DevOnDeck/tree/Mobile) | [Mobile/](https://github.com/nourbouzayeni/DevOnDeck/tree/Mobile/Mobile) | Flutter screens, API client, native document handlers and widget tests |

## Local setup

The commands below use PowerShell. Install Git, JDK 25, PostgreSQL and Node.js 22.12 or later with npm. Set `JAVA_HOME` to your JDK 25 installation. For mobile development, use Flutter 3.47.7 or a compatible SDK with Dart 3.10 or later in the 3.x series. Run `flutter doctor` to check the toolchain for your target device.

### 1. Get the source code

For a fresh checkout, clone the web branch and add the mobile branch as a sibling worktree. This keeps both available at the same time.

```powershell
git clone --branch Dev-Web https://github.com/nourbouzayeni/DevOnDeck.git DevOnDeck
Set-Location DevOnDeck
git worktree add --track -b Mobile ..\DevOnDeck-Mobile origin/Mobile
```

Already cloned the repository? Run `git worktree list` first. If both branches are checked out, use their existing folders. If the local `Mobile` branch exists without a worktree, use `git worktree add ..\DevOnDeck-Mobile Mobile`.

### 2. Configure PostgreSQL

Start PostgreSQL. The backend defaults to database `devondeck_db`, user `postgres` and port `5432` on localhost. Create the database once in pgAdmin or with the following command.

```powershell
createdb -U postgres devondeck_db
```

Set `DB_PASSWORD` in the terminal that starts Spring Boot. PowerShell prompts for the password so it stays out of your command history.

```powershell
$env:DB_PASSWORD = (Get-Credential -UserName postgres -Message "Local PostgreSQL password").GetNetworkCredential().Password
```

Alternatively, create an ignored file named `backend/.devondeck-local.properties` containing `DB_PASSWORD=your_local_password`. Start the backend from the repository root or from `backend/` so it finds this file. Keep local credentials out of Git.

For a different database or user, set `SPRING_DATASOURCE_URL` and `SPRING_DATASOURCE_USERNAME`. See [application.properties](backend/src/main/resources/application.properties) for the defaults.

### 3. Start the backend

From the `DevOnDeck` root, in the same terminal, run the Maven Wrapper.

```powershell
Set-Location backend
.\mvnw.cmd spring-boot:run
```

On macOS or Linux, use `./mvnw spring-boot:run` from `backend/`.

The API listens at `http://localhost:8080/api`. On startup, [schema.sql](backend/src/main/resources/schema.sql) handles existing application tables and Hibernate creates or updates mapped tables. The [admin initializer](backend/src/main/java/com/devondeck/backend/config/AdminSeeder.java) creates a local administrator if the account is absent. Replace the development credentials before exposing the service to other users.

Check the public API at [localhost:8080/api/offers](http://localhost:8080/api/offers). An empty array is expected on a new database.

### 4. Start the website

Open a second terminal at the `DevOnDeck` root.

```powershell
Set-Location frontend
npm ci
npm run dev
```

Open the URL printed by Vite, usually [localhost:5173](http://localhost:5173). The [Vite proxy](frontend/vite.config.js) forwards `/api` to port 8080. The web client also accepts `VITE_API_ROOT` with a full URL ending in `/api`.

### 5. Start the Flutter app

Keep the backend running. From a new terminal at the `DevOnDeck` root, run the following commands.

```powershell
Set-Location ..\DevOnDeck-Mobile\Mobile
flutter pub get
flutter devices
flutter run -d windows
```

Replace `windows` with the device ID shown by `flutter devices` to run on another target. React does not need to be running.

| Target | API base URL |
| --- | --- |
| Windows desktop or iOS simulator on the backend machine | `http://127.0.0.1:8080/api` |
| Android Studio emulator | `http://10.0.2.2:8080/api` |
| Physical phone | Set `API_BASE_URL` to the backend computer’s reachable address, including `/api`. |

For a phone on the same trusted development network, replace the example IP with your computer’s LAN address.

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8080/api
```

Use Android, iOS or Windows to exercise native PDF and photo features. Building for iOS requires macOS and Xcode.

## Try a complete workflow

1. **Recruiter** — Register, sign in, complete the company profile and publish a job requiring Java, Spring Boot, React and Docker.
2. **Developer** — In a separate browser profile or on mobile, create a developer account. Add Java, Spring Boot and React to the profile. Save a CV with at least one populated field, a structured entry or a PDF.
3. **Developer** — Open the recommended offer, check the match and apply. A second application to the same listing is blocked.
4. **Recruiter** — Open the new application notification, review the CV, send a message and accept the application. Acceptance locks the decision.
5. **Developer** — Refresh the dashboard. Check the accepted count, notification and inbox. Open **My applications** on the web to inspect the individual status.

For a larger demo, [seed_job_offers.sql](backend/scripts/seed_job_offers.sql) can add up to ten sample offers. It requires existing recruiter accounts with `@example.test` emails and company names matching the script. It skips missing companies and existing titles for the same recruiter.

## How matching works

Both clients compare the distinct skills requested in each offer with the developer’s profile, structured CV and readable PDF text. They recognize aliases such as `JS` and `JavaScript` and distinguish whole terms such as `Java` and `JavaScript`.

**Match = matched required skills ÷ distinct required skills × 100**

The example above gives **75%** because the developer has three of four requested skills. The score measures skill coverage. It does not estimate hiring probability or proficiency. If there are no required skills or no profile or CV evidence, no percentage is shown.

PDF uploads are limited to **10 MB**. PDFBox reads selectable text from the first **40 pages**. Developers can review suggested profile updates before saving. Scanned PDFs need a text layer for extraction.

## API overview

All paths below start with `/api`. Authentication uses a Spring Security session cookie. Keep the cookie between requests. For protected writes, fetch `GET /auth/csrf` in the same session and send the returned token in the `X-CSRF-TOKEN` header.

| Area | Main endpoints |
| --- | --- |
| Accounts | `POST /auth/register/developer`, `POST /auth/register/recruiter`, `POST /auth/signin`, `GET /auth/me`, `POST /auth/logout` |
| Profiles and companies | `/developers`, `/profiles/me`, `/profiles/{id}`, `/recruiters`, `/recruiter/profile` |
| Developer workspace | `/workspace`, `/workspace/cv`, `/workspace/cv/file`, `/workspace/cv/text` |
| Listings | `/offers`, `/offers/mine`, `/offers/{id}/status`, `/jobs` |
| Applications | `POST /applications`, `GET /applications/mine`, `/recruiter/applications`, `PATCH /recruiter/applications/{id}/status` |
| Messages and alerts | `/messages/contacts`, `/messages/{id}`, `/recruiter/notifications`. Developer alerts are included in `/workspace`. |
| Complaints and administration | `/reclamations`, `/admin/reclamations`, `/admin/dashboard/stats` |

An application must contain exactly one listing identifier. Use `offerId` for a listing from `/offers` and `jobId` for a listing from `/jobs`. The two sources can share numeric IDs.

## Tests

Run each group in its indicated folder. Backend integration tests start Spring Boot and use PostgreSQL. Run them in a separate terminal against a dedicated database with the same password configuration as above.

| Folder | Commands |
| --- | --- |
| `frontend/` | `npm run lint` · `node --test src/pages/profiles/*.test.js` · `npm run build` |
| `DevOnDeck-Mobile/Mobile/` | `flutter analyze` · `flutter test` |

From `backend/`, create the test database once and run the integration suite.

```powershell
createdb -U postgres devondeck_test
$env:SPRING_DATASOURCE_URL = "jdbc:postgresql://localhost:5432/devondeck_test"
.\mvnw.cmd test
```

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Maven reports a missing PDFBox or FontBox JAR after a connection reset | Check access to Maven Central, then run `.\mvnw.cmd -U test-compile` from `backend/`. |
| PostgreSQL rejects the password | Check the environment of the terminal or IDE that launches Spring Boot and the local properties file location. |
| Web and mobile show different data | Confirm both clients use the same backend and account. On the Android emulator, use `10.0.2.2` to reach the host. |
| An offer is missing | Check the publication status, deadline and whether the recruiter published it in the database currently in use. |
| Flutter changes `pubspec.lock` after a pull | Compare `flutter --version` with the team’s SDK and review the dependency diff before committing it. |

## Team

**Institut supérieur de gestion de Bizerte** · Integrated project · 2026–2027

Malek Azzouz · Malek Lahbib · Maram Joudi · Nour Bouzayeni · Jamila Kefi
