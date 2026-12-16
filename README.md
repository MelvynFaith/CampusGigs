# CampusGigs

A campus freelance marketplace with escrow-protected contracts, weighted bid ranking, milestone-based delivery, and automated dispute resolution.

## About this repository

CampusGigs is a course project at UKWMS. The full commit history is on the campus Git server; this repository is a snapshot of it. Architecture and design by Efraim Melvyn Rafelino Lahai.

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

## Running the tests

### Backend

```bash
cd campusgigs-backend
mvn test    # requires Docker (Testcontainers starts PostgreSQL)
```

### Mobile

```bash
cd campusgigs-mobile
flutter analyze
flutter test
```

`BASE_URL` must be passed with `--dart-define=BASE_URL=<api-base-url>` for a real-device build. The built-in default only works from the Android emulator.

## Architecture

- **Backend** — strict three-layer flow (Controller → Service → Repository). Every response uses a uniform `ApiResponse<T>` envelope. Escrow fund movements (lock, release, refund) run through a single transactional escrow facade; wallet top-ups go through WalletService. State changes fan out through an event/observer chain. Schema is managed exclusively by Flyway migrations.
- **Mobile** — feature-first Clean Architecture with a one-way dependency flow (`presentation → application → domain ← data`). Errors are modeled as values (`Either<Failure, T>`), one BLoC per feature, dependency injection via GetIt.

## Configuration

No secrets are committed. The backend reads configuration from environment variables (e.g. `JWT_SECRET`, datasource settings); the mobile app reads its API base URL from a compile-time `--dart-define=BASE_URL=...`.

## License

Proprietary. All rights reserved.
