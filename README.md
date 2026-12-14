# AssistQR

AssistQR is a full-stack attendance management system that uses time-limited QR codes and geolocation validation to provide a reliable attendance workflow for educational institutions.

The platform is being developed with Flutter for the mobile application and ASP.NET Core for the REST API.

> **Project status:** Development MVP. Authentication, enrollment, named class sessions, QR attendance validation, student attendance history, and teacher attendance roster are implemented in code. Live MySQL/device verification is still pending. The project is not production-ready.

## Main Features

- Student registration and JWT login; teacher accounts are provisioned separately.
- Role-based access for students and teachers.
- Subject listing and student self-enrollment.
- Teacher class-session creation, editing, deletion while scheduled, QR generation, and class closing.
- Attendance registration using a temporary QR token, class schedule, enrollment, and geolocation checks.
- Duplicate attendance prevention in both service logic and the database.
- Student-owned attendance history, grouped by subject in Flutter.
- Teacher attendance roster API and Flutter screen.
- Automated backend and Flutter tests for implemented behavior.

## Technology Stack

### Frontend

- Flutter
- Dart
- Provider
- REST API consumption
- JSON serialization

### Backend

- ASP.NET Core
- C#
- RESTful controllers
- Dependency injection
- Swagger / OpenAPI
- JWT authentication
- Asynchronous programming

### Database and Tools

- MySQL
- Git
- GitHub
- Unit testing and mocks

## Application Flow

```text
Flutter UI
    -> Provider
    -> HTTP service
    -> ASP.NET Core controller
    -> Service interface
    -> Application service
    -> Repository
    -> MySQL
    -> JSON response
```

Each layer has a specific responsibility:

- **Controllers** handle HTTP requests and responses.
- **DTOs** define the data exchanged through the API.
- **Interfaces** establish contracts between components.
- **Services** contain business rules.
- **Repositories** manage data persistence.
- **Providers** manage application state in Flutter.

## Repository Structure

```text
AssistQR/
|-- backend/       ASP.NET Core REST API
|-- db/            Database scripts and schema
|-- frontend/      Flutter application
|-- db/            Schema, demo fixtures, and integrity-check scripts
|-- tmp/           Local working documents; not a published docs directory
|-- .gitignore
`-- README.md
```

## API Conventions

- Base path: `/api/v1`
- Data format: JSON
- Authentication: Bearer JWT
- Local communication: HTTP/HTTPS
- Standard HTTP status codes

Successful response shapes are endpoint-specific. Attendance validation errors use `ProblemDetails` with a stable `code` field.

### Current attendance endpoints

```json
POST /api/v1/auth/register
POST /api/v1/auth/login
GET  /api/v1/enrollments/available-subjects
GET  /api/v1/enrollments/mine
POST /api/v1/enrollments/{subjectId}
GET  /api/v1/attendance/mine
POST /api/v1/attendance
GET  /api/v1/classes/{classSessionId}/attendances
```

`attendance/mine` is student-only and derives the student ID from the JWT. The class attendance roster is teacher-only and only returns records for a class owned by that teacher. The API does not accept either identity from Flutter request bodies.

## Prerequisites

Install the following tools:

- .NET 10 SDK
- Git
- Visual Studio, Visual Studio Code, or JetBrains Rider

- MySQL 8.0 or compatible MySQL server
- Flutter SDK (see `frontend/assistqr/pubspec.yaml` for the minimum Dart SDK)

## Running the Backend

From the repository root, create the schema once on an empty local database:

```powershell
mysql -u root -p < db\01_create_database.sql
```

For repeatable development fixtures, use `db\04_add_demo_fixture_data.sql`; it does not truncate or update existing rows. It creates test-only accounts: `laura.gomez@assistqr.test` and `carlos.fernandez@assistqr.test` use `AssistQR-Demo-Teacher-2026!`; `ana.lopez@assistqr.test` and `martin.diaz@assistqr.test` use `AssistQR-Demo-Student-2026!`. These public demo credentials must never be used in production. The older `db\02_insert_test_data.sql` truncates every project table before inserting fixtures, so do not run it against data you need to keep. `db\03_integrity_tests.sql` contains intentionally invalid inserts; run one negative case at a time and expect MySQL to reject it.

For a database that already has the schema, run `db\05_add_class_name.sql` once to add and backfill class names. For a fresh database, `db\01_create_database.sql` already creates the column.

Configure local secrets from `backend\AssistQR` (replace the placeholders with local values):

```powershell
dotnet user-secrets set "ConnectionStrings:AssistQrDb" "Server=localhost;Port=3306;Database=db_assistqr;User ID=<USER>;Password=<PASSWORD>" --project .\AssistQR.Api\AssistQR.Api.csproj
dotnet user-secrets set "Jwt:SigningKey" "<A-RANDOM-SECRET-AT-LEAST-32-UTF8-BYTES>" --project .\AssistQR.Api\AssistQR.Api.csproj
```

Then run the backend:

```powershell
cd backend\AssistQR
dotnet restore
dotnet run --project .\AssistQR.Api\AssistQR.Api.csproj --launch-profile http
```

Swagger is available in the default development profile at:

```text
https://localhost:7059/swagger
http://localhost:5169/swagger
```

Run Flutter for the local browser from the repository root:

```powershell
cd frontend\assistqr
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5169/api/v1
```

For a physical phone, bind the API to the local network with `--urls http://0.0.0.0:5169` and set `API_BASE_URL` to the PC's LAN IP. Both devices must be on the same network; do not use `localhost` in the phone's API URL.

Run the automated tests from the repository root:

```powershell
dotnet test .\backend\AssistQR\AssistQR.slnx
cd frontend\assistqr
flutter test
```

## Configuration and Secrets

Passwords, JWT signing keys, database credentials, and third-party API tokens must never be committed.

Sensitive development values should be stored using:

- ASP.NET Core User Secrets
- Environment variables
- Secure configuration provided by the deployment platform

## Development Workflow

1. Implement one small and testable change at a time.
2. Review modified files before staging them.
3. Build the affected project.
4. Run the relevant automated tests.
5. Create a clear commit.
6. Push only after verifying the change locally.

Examples of professional commit messages:

```text
chore: initialize project repository
feat(auth): add user registration endpoint
test(attendance): validate expired QR tokens
fix(classes): prevent attendance on closed sessions
docs: update local setup instructions
```

## Remaining work

- [ ] Run end-to-end checks against a freshly created MySQL database and a physical device.
- [ ] Verify enrollment, QR attendance, named classes, and the roster screen with real MySQL data.
- [ ] Update the original TDP/README only where the implemented behavior has been confirmed; keep future scope clearly labeled.
- [ ] Add continuous integration and deployment only after the MVP behavior is verified.

## License

No license has been selected for this project yet.
