# DevOnDeck  Skill-Based Recruitment Platform

DevOnDeck is a full-stack web and mobile recruitment platform designed to connect developers with recruiters through skill-based job matching, professional profiles, CV analysis and direct communication.

Developed as part of our third-year Business Intelligence integrated project at the Institut Supérieur de Gestion de Bizerte.

## Live Demo

| Service | Access |
|---|---|
| Web application | [Launch DevOnDeck](https://devondeck-1.onrender.com) |
| Backend API | [Spring Boot API](https://devondeck-7nnn.onrender.com/api/offers) |
| Database | Neon PostgreSQL |
| Mobile application | Flutter |

> The application is hosted on Render's free infrastructure. The first request may take longer while the backend starts.

<img width="1800" alt="DevOnDeck interface" src="https://github.com/user-attachments/assets/74007307-fd47-49a2-b0b8-7ea3654d5bef" />

## Project Overview

Traditional recruitment platforms often rely heavily on job titles and keyword searches. DevOnDeck introduces a more structured approach based on the relationship between a developer's technical skills and the requirements of a job offer.

### Objectives

- Simplify recruitment within the software development industry.
- Help developers identify opportunities relevant to their technical skills.
- Help recruiters evaluate candidates through structured professional profiles.
- Centralize job offers, applications, CVs and communication.
- Provide a consistent experience across web and mobile applications.

## Key Features

| Visitor | Developer | Recruiter | Administrator |
|---|---|---|---|
| Browse job offers | Manage professional profile | Manage company profile | Monitor platform statistics |
| Explore developers | Import and manage CV | Publish job offers | Manage complaints |
| Create an account | View skill compatibility | Search developers | Respond to complaints |
| Explore the platform | Apply for jobs | Review applications | Update complaint status |
| | Track applications | Download candidate CVs | |
| | Exchange messages | Contact candidates | |
| | Receive notifications | Receive notifications | |

## Added Value

### Skill-Based Job Matching

DevOnDeck compares the technical requirements of a job offer with the skills available in a developer's profile and CV.

**Matching score = (Matched required skills / Total distinct required skills) × 100**

For example:

| Required skill | Developer's profile |
|---|---|
| Java | Matched |
| Spring Boot | Matched |
| React | Matched |
| Docker | Missing |

**Compatibility score: 75%**

The matching mechanism recognizes common aliases, such as JS and JavaScript, while distinguishing different technologies such as Java and JavaScript.

The score represents technical skill coverage, not hiring probability or professional proficiency.

### CV Analysis

- PDF import and text extraction using Apache PDFBox.
- Identification of relevant technical skills.
- Structured CV management.
- Suggested professional profile enrichment.
- Maximum upload size of 10 MB.
- Text extraction from the first 40 pages of readable PDFs.

### Cross-Platform Synchronization

The React website and Flutter mobile application communicate with the same Spring Boot REST API and PostgreSQL database.

Users can access their accounts and retrieve updated application data across supported platforms.

### Integrated Recruitment Workflow

DevOnDeck combines job discovery, skill matching, applications, candidate evaluation, messaging and notifications within a single platform.

## System Architecture

```mermaid
flowchart TD
    A[React Web Application] -->|REST API / HTTPS| C[Spring Boot Backend]
    B[Flutter Mobile Application] -->|REST API| C
    C --> D[Spring Security]
    C --> E[Business Logic]
    E --> F[Spring Data JPA]
    F --> G[(PostgreSQL Database)]
    E --> H[PDFBox CV Extraction]
```

## Technology Stack

| Layer | Technologies |
|---|---|
| Web frontend | React 19, JavaScript, Vite, React Router, CSS |
| Mobile frontend | Flutter, Dart |
| Backend | Java 25, Spring Boot 4 |
| Security | Spring Security, session authentication, CSRF protection |
| Data persistence | Spring Data JPA, Hibernate |
| Database | PostgreSQL, Neon |
| CV processing | Apache PDFBox |
| API | REST, JSON |
| Deployment | Docker, Render |
| Version control | Git, GitHub |
| Project management | Scrum, Jira, UML |

## Repository Structure

```text
DevOnDeck/
├── frontend/          React web application
├── backend/           Spring Boot REST API
│   ├── src/
│   ├── scripts/
│   ├── Dockerfile
│   └── pom.xml
└── README.md
```

The Flutter mobile application is available in the [Mobile branch](https://github.com/nourbouzayeni/DevOnDeck/tree/Mobile).

| Branch | Purpose |
|---|---|
| main | Integrated project and deployment configuration |
| Dev-Web | Web application development |
| Mobile | Flutter mobile application development |

## Local Installation

### Prerequisites

- Git
- JDK 25
- Node.js 22.12 or later
- PostgreSQL
- Flutter SDK for mobile development

### 1. Clone the repository

```bash
git clone https://github.com/nourbouzayeni/DevOnDeck.git
cd DevOnDeck
```

### 2. Configure PostgreSQL

Create a local database named `devondeck_db`.

```sql
CREATE DATABASE devondeck_db;
```

Configure the backend environment variables.

```properties
DB_URL=jdbc:postgresql://localhost:5432/devondeck_db
DB_USERNAME=postgres
DB_PASSWORD=your_local_password
```

Never commit real database credentials to GitHub.

### 3. Start the backend

```bash
cd backend
./mvnw spring-boot:run
```

On Windows:

```powershell
.\mvnw.cmd spring-boot:run
```

Backend API: `http://localhost:8080/api`

### 4. Start the React application

Open a separate terminal.

```bash
cd frontend
npm ci
npm run dev
```

Web application: `http://localhost:5173`

### 5. Start the Flutter application

From the repository root:

```bash
git worktree add --track -b Mobile ../DevOnDeck-Mobile origin/Mobile
cd ../DevOnDeck-Mobile/Mobile
flutter pub get
flutter devices
flutter run
```

Configure the API address according to the target device.

| Environment | API address |
|---|---|
| Windows desktop | `http://127.0.0.1:8080/api` |
| Android emulator | `http://10.0.2.2:8080/api` |
| Physical device | Backend computer's local network address |

## Cloud Deployment

```mermaid
flowchart LR
    A[User Browser] --> B[React - Render]
    B -->|HTTPS REST API| C[Spring Boot - Render Docker]
    C -->|JDBC / SSL| D[(Neon PostgreSQL)]
```

The production web application uses:

- **Render:** React frontend hosting.
- **Render and Docker:** Spring Boot backend hosting.
- **Neon:** Cloud PostgreSQL database.
- **Environment variables:** Database credentials and deployment configuration.
- **HTTPS:** Communication between the hosted frontend and backend.

The frontend API address is configured through `VITE_API_ROOT`.

Backend deployment configuration includes database connection settings, CORS policies and session cookie settings.

## REST API Overview

All endpoints use the `/api` prefix.

| Module | Endpoints |
|---|---|
| Authentication | `/auth/signin`, `/auth/me`, `/auth/logout` |
| Registration | `/auth/register/developer`, `/auth/register/recruiter` |
| Developer profiles | `/developers`, `/profiles/me`, `/profiles/{id}` |
| Recruiter profiles | `/recruiters`, `/recruiter/profile` |
| CV management | `/workspace/cv`, `/workspace/cv/file`, `/workspace/cv/text` |
| Job offers | `/offers`, `/offers/mine`, `/jobs` |
| Applications | `/applications`, `/applications/mine`, `/recruiter/applications` |
| Messaging | `/messages/contacts`, `/messages/{id}` |
| Notifications | `/recruiter/notifications` |
| Complaints | `/reclamations`, `/admin/reclamations` |
| Administration | `/admin/dashboard/stats` |

## Security

The application implements:

- Session-based authentication.
- Role-based access control.
- Protected API endpoints.
- CSRF protection.
- CORS configuration.
- Profile ownership restrictions.
- Duplicate application prevention.
- Environment-based credential management.
- Separation between administrative and recruitment functionality.

Administrators manage platform operations and complaints rather than participating in recruitment conversations.

## Project Management

The project follows the Scrum methodology, supported by Jira and GitHub.

Development activities include:

- Requirements analysis.
- Product backlog definition.
- Sprint planning.
- User stories and acceptance criteria.
- UML use case, sequence and class diagrams.
- Web and mobile implementation.
- API integration.
- Functional testing.
- Sprint reviews.
- Deployment.

## Demonstration Scenario

1. A recruiter creates an account and completes their company profile.
2. The recruiter publishes a job offer with technical requirements.
3. A developer creates a professional profile and imports a CV.
4. DevOnDeck calculates the developer's skill compatibility with the offer.
5. The developer submits an application.
6. The recruiter reviews the application and candidate CV.
7. Both users communicate through the messaging system.
8. The recruiter updates the application status.
9. The developer receives a notification and tracks the decision.

## Testing

| Component | Commands |
|---|---|
| React | `npm run lint`, `npm run build` |
| React profile tests | `node --test src/pages/profiles/*.test.js` |
| Spring Boot | `./mvnw test` |
| Flutter | `flutter analyze`, `flutter test` |

Backend integration tests should use a dedicated test database rather than the production database.

## Future Improvements

- Semantic skill matching.
- Skill proficiency and experience-based scoring.
- Advanced recruitment analytics.
- Improved CV information extraction.
- Explainable job recommendations.
- Automated CI/CD pipelines.
- Expanded automated testing.

## Development Team

| Team member |
|---|
| Malek Azzouz |
| Malek Lahbib |
| Maram Joudi |
| Nour Bouzayeni |
| Jamila Kefi |







