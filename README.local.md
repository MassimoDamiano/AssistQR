# AssistQR

AssistQR is a full-stack attendance management platform for educational institutions. It uses time-limited QR codes, user identity, enrollment checks, and geolocation validation to provide a secure and auditable attendance workflow.

The mobile application will be built with Flutter and Dart. The REST API is being built with ASP.NET Core and C#, with MySQL as its relational database.

> **Project status:** Early development. The ASP.NET Core project and initial database schema exist, but the AssistQR API endpoints, Flutter application, persistence integration, and deployment configuration are not implemented yet.

## Project Goals

AssistQR is designed to support the following workflow:

1. Teachers create and manage subjects.
2. Students enroll in available subjects.
3. Teachers create and open class sessions.
4. The API generates a temporary QR code for an open class.
5. Students scan the QR code with the Flutter application.
6. The API verifies identity, authorization, enrollment, QR validity, class status, geolocation, and duplicate attendance.
7. Teachers review attendance records and class statistics.

## Planned Features

- User registration and login.
- JWT-based authentication.
- Teacher and student roles.
- Subject management.
- Student enrollment management.
- Class session scheduling and status management.
- Time-limited QR code generation.
- Geolocation and allowed-radius validation.
- Duplicate attendance prevention.
- Attendance history and class statistics.
- Global error handling with safe client responses.
- Endpoint-specific rate limiting.
- Unit tests for business rules and authorization.
- Flutter and backend deployment.

## Technology Stack

### Frontend

- Flutter
- Dart
- Provider for state management
- HTTP services and repositories
- REST and JSON

### Backend

- .NET 10
- ASP.NET Core Web API
- C#
- Controllers and dependency injection
- Swagger / OpenAPI
- JWT authentication and policy-based authorization
- Asynchronous programming with `Task`, `async`, and `await`

### Data and Tooling

- MySQL
- Git and GitHub
- Unit testing, mocks, and assertions
- Continuous integration and deployment (planned)

## Application Architecture

The application will use a simple layered architecture. Components will only be introduced when they have a concrete responsibility.

```text
Flutter UI
    -> Provider
    -> Repository / HTTP service
    -> ASP.NET Core controller
    -> Service interface
    -> Application service
    -> DbContext or external API client
    -> MySQL or external API
    -> JSON response
```

### Backend Responsibilities

- **Controllers:** Receive HTTP requests, call application services, and return HTTP responses.
- **DTOs:** Define the JSON contracts accepted and returned by the API.
- **Entities:** Represent internal business and persistence data.
- **Service interfaces:** Define the operations offered by application services.
- **Services:** Implement business rules and authorization checks.
- **Data:** Configure persistence and the Entity Framework Core database context when database integration begins.
- **Clients:** Encapsulate outgoing HTTP communication if the backend needs an external API.

Repositories will only be introduced if they provide a concrete benefit beyond the persistence operations already provided by Entity Framework Core. Unnecessary generic abstractions will be avoided.

### Planned Backend Structure

```text
AssistQR.Api/
|-- Controllers/
|-- DTOs/
|   `-- <Feature>/
|-- Entities/
|-- Services/
|   `-- Interfaces/
|-- Data/                 Added when persistence is integrated
|-- Clients/              Added only for external API integrations
|-- Program.cs
`-- appsettings.json
```

Features will be implemented vertically, one use case at a time:

```text
DTO contract
    -> service interface
    -> service implementation
    -> controller endpoint
    -> authorization and security controls
    -> unit tests
    -> persistence integration
```

## DTO Strategy

Request and response DTOs will be kept separate.

```text
Request DTO -> receives only permitted input
Entity      -> stores internal application data
Response DTO -> exposes only necessary output
```

For example, a registration request may contain a password, the internal entity stores a password hash, and the response contains neither value. This separation creates explicit API contracts, reduces accidental data exposure, and helps prevent over-posting.

## API Conventions

- Base path: `/api/v1`
- Exchange format: JSON
- Authentication: Bearer JWT
- Local communication: HTTP and HTTPS
- Production communication: HTTPS only
- Standard HTTP status codes

### Successful Response

```json
{
  "success": true,
  "message": "Operation completed successfully",
  "data": {}
}
```

### Error Response

```json
{
  "success": false,
  "message": "An unexpected error occurred",
  "errors": [],
  "traceId": "00-ab12..."
}
```

The `traceId` allows an error to be correlated with internal logs without exposing implementation details to the client.

Endpoint-specific contracts will be documented after their behavior has been implemented and tested.

## Security Approach

AssistQR will apply Zero Trust security principles from the beginning. The project does not currently claim to implement a complete enterprise Zero Trust Architecture.

### Core Principles

- **Verify explicitly:** Validate identity, context, and access conditions for every protected operation.
- **Least privilege:** Grant users only the permissions required for their role and resources.
- **Deny by default:** Reject access unless all required conditions are satisfied.

Authentication and authorization are separate concerns:

```text
Authentication -> establishes who the user is
Authorization  -> determines what that user can do with a specific resource
```

A valid JWT will not be sufficient to access every resource. Services will also verify ownership, role, enrollment, class state, QR validity, and other operation-specific conditions.

### Attendance Verification

A request to register attendance will be accepted only after verifying:

1. The JWT is valid.
2. The user account is active.
3. The user has the student role.
4. The student is enrolled in the subject.
5. The class session is open.
6. The QR token belongs to that class and has not expired.
7. The student is within the allowed geographic radius.
8. Attendance has not already been registered.

### Rate Limiting

Rate limiting policies will be applied according to endpoint risk rather than using one arbitrary limit for the entire API.

- Authentication endpoints will use strict limits to reduce brute-force attempts.
- Attendance registration will be limited per authenticated student.
- General read endpoints will use broader limits.
- Rejected requests will return `429 Too Many Requests`.
- Limits will be validated with load tests before production deployment.

Rate limiting is an abuse-control mechanism and does not replace authentication or authorization.

### Error Handling and Logging

- Unhandled exceptions will be processed by a global exception handler.
- Production responses will never expose stack traces, SQL statements, file paths, secrets, or internal class names.
- Detailed exceptions will be logged internally with a correlation identifier.
- Development may provide additional diagnostics for local debugging.
- Passwords, complete JWTs, active QR tokens, and sensitive personal data will not be written to logs.

### Secrets and Transport

- Passwords, JWT signing keys, database credentials, and third-party tokens must never be committed.
- Local secrets will use ASP.NET Core User Secrets or environment variables.
- Production secrets will use the selected hosting platform's secure configuration.
- Production traffic will use HTTPS.
- CORS will allow only explicitly approved frontend origins.

## Repository Structure

```text
AssistQR/
|-- backend/       ASP.NET Core REST API
|-- db/            Database schema and scripts
|-- frontend/      Flutter application (planned)
|-- docs/          Verified technical documentation (planned)
|-- .gitignore
`-- README.md
```

## Prerequisites

The current backend requires:

- .NET 10 SDK
- Git
- Visual Studio, Visual Studio Code, or JetBrains Rider

MySQL and Flutter will be required when persistence integration and frontend development begin.

## Running the Backend

From the repository root:

```powershell
cd backend\AssistQR
dotnet restore
dotnet run --project AssistQR.Api\AssistQR.Api.csproj
```

Using the default development profile, Swagger is available at:

```text
https://localhost:7059/swagger
http://localhost:5169/swagger
```

The current API still contains template code and does not expose production-ready AssistQR endpoints.

## Development Workflow

1. Implement one small, testable change at a time.
2. Review all modified files before staging them.
3. Build the affected project.
4. Run the relevant automated tests.
5. Create a focused commit with a professional message.
6. Push only after the change has been verified locally.

Example commit messages:

```text
chore: initialize project structure
feat(subjects): add subject creation contract
feat(security): configure authentication rate limiting
test(attendance): reject expired QR tokens
fix(errors): prevent exception details from leaking
docs: document local backend setup
```

## Roadmap

- [ ] Remove the initial ASP.NET Core template example.
- [ ] Complete the minimal backend folder structure.
- [ ] Implement the first subject feature vertically.
- [ ] Add unit test projects.
- [ ] Integrate MySQL persistence.
- [ ] Implement authentication and resource authorization.
- [ ] Add global exception handling and safe error responses.
- [ ] Add endpoint-specific rate limiting.
- [ ] Implement subjects and enrollments.
- [ ] Implement class sessions and temporary QR codes.
- [ ] Implement attendance and geolocation validation.
- [ ] Add the Flutter application.
- [ ] Add integration and security tests.
- [ ] Configure continuous integration.
- [ ] Deploy the backend and frontend.

## References

- [NIST SP 800-207: Zero Trust Architecture](https://csrc.nist.gov/pubs/sp/800/207/final)
- [ASP.NET Core rate limiting middleware](https://learn.microsoft.com/aspnet/core/performance/rate-limit)
- [ASP.NET Core error handling](https://learn.microsoft.com/aspnet/core/fundamentals/error-handling)

## License

No license has been selected for this project yet.
