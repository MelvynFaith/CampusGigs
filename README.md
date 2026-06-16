# CampusGigs

A campus freelance marketplace with escrow-protected contracts, weighted bid ranking, milestone-based delivery, and automated dispute resolution.

## Components

| Path                  | Stack                              | Description                          |
| --------------------- | ---------------------------------- | ------------------------------------ |
| `campusgigs-backend/` | Java 21 · Spring Boot 3.3 · Maven  | REST API, escrow engine, ranking, SSE |
| `campusgigs-mobile/`  | Flutter 3.x · BLoC                 | Mobile client (Clean Architecture)   |

## Features

- **Escrow-protected contracts** — funds held centrally and released on milestone completion.
- **Weighted bid ranking** — bids scored on price competitiveness, reputation, and completion rate.
- **Milestone delivery** — staged delivery and approval flow per contract.
- **Automated dispute resolution** — overdue contracts are auto-disputed and resolved by policy.
- **Real-time updates** — server-sent events stream contract and bid changes to clients.

## Getting started

### Backend

```bash
cd campusgigs-backend
mvn spring-boot:run -Dspring-boot.run.profiles=dev   # requires local PostgreSQL
mvn test                                             # requires Docker (Testcontainers)
mvn clean package -DskipTests                        # build JAR
```

### Mobile

```bash
cd campusgigs-mobile
flutter pub get
flutter packages pub run build_runner build --delete-conflicting-outputs
flutter run --dart-define=BASE_URL=<api-base-url>
flutter test
```

## Architecture

- **Backend** — strict three-layer flow (Controller → Service → Repository). Every response uses a uniform `ApiResponse<T>` envelope. Wallet mutations are centralized behind a single transactional escrow facade. State changes fan out through an event/observer chain. Schema is managed exclusively by Flyway migrations.
- **Mobile** — feature-first Clean Architecture with a one-way dependency flow (`presentation → application → domain ← data`). Errors are modeled as values (`Either<Failure, T>`), one BLoC per feature, dependency injection via GetIt.

## Configuration

No secrets are committed. The backend reads configuration from environment variables (e.g. `JWT_SECRET`, datasource settings); the mobile app reads its API base URL from a compile-time `--dart-define=BASE_URL=...`.

## License

Proprietary. All rights reserved.
