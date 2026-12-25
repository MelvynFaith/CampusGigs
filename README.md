# CampusGigs

[![Backend CI](https://github.com/MelvynFaith/CampusGigs/actions/workflows/backend.yml/badge.svg?branch=main)](https://github.com/MelvynFaith/CampusGigs/actions/workflows/backend.yml)
[![Flutter CI](https://github.com/MelvynFaith/CampusGigs/actions/workflows/flutter.yml/badge.svg?branch=main)](https://github.com/MelvynFaith/CampusGigs/actions/workflows/flutter.yml)

A freelance marketplace for students. Clients post gigs, freelancers bid, and the money waits in escrow until the work is approved. A personal project by Efraim Melvyn Rafelino Lahai.

| Browse gigs | Ranked bids | Escrow and milestones | Wallet |
| --- | --- | --- | --- |
| ![Browse gigs](docs/screenshots/browse.png) | ![Ranked bids](docs/screenshots/bids.png) | ![Contract with milestones](docs/screenshots/contract.png) | ![Wallet](docs/screenshots/wallet.png) |

## Features

- **Escrow:** the agreed amount is locked when a bid is selected and released on approval.
- **Bid ranking:** 40% price, 35% reputation, 25% completion rate. Price first and reputation first are also available.
- **Milestones:** deliver, review and pay a contract in parts.
- **Disputes:** raised by either side, or automatically when a contract is overdue or out of revisions. An admin decides how the escrow is split.
- **Chat, notifications and live updates** over server-sent events.
- **Admin dashboard:** users, gigs, contracts, disputes, reports and audit log.

Wallet balances are simulated. No real payment provider is connected.

## Quick start

You need Docker, and Flutter 3.35 for the app.

```bash
cp .env.example .env
# In .env: set JWT_SECRET (openssl rand -hex 32) and SPRING_PROFILES_ACTIVE=dev
docker compose up --build
```

The API runs on <http://localhost:8080>. Then start the app on an Android emulator:

```bash
cd campusgigs-mobile
flutter pub get
flutter run
```

On a real device, pass the address of your computer: `flutter run --dart-define=BASE_URL=http://192.168.1.10:8080`.

### Demo accounts

Only created with the `dev` profile. The password is `TestPass123`.

| Role | Email |
| --- | --- |
| Client | `client1@test.com`, `client2@test.com` |
| Freelancer | `freelancer1@test.com`, `freelancer2@test.com` |
| Admin | `admin@test.com` |

The `dev` profile also serves the API docs at <http://localhost:8080/swagger-ui.html>.

### Backend without Docker Compose

Needs Java 21 and Maven.

```bash
docker compose up -d db
cd campusgigs-backend
mvn spring-boot:run -Dspring-boot.run.profiles=dev
```

## Architecture

```mermaid
flowchart LR
  subgraph app [Flutter app]
    UI[Pages] --> BLoC[BLoCs and cubits] --> Repo[Repositories]
  end
  subgraph api [Spring Boot API]
    C[Controllers] --> S[Services]
    S --> E[Escrow facade]
    S -- events --> L[Listeners: notifications, audit, reputation]
  end
  Repo -- REST --> C
  L -- server-sent events --> BLoC
  S --> DB[(PostgreSQL)]
  E --> DB
```

| Path | Stack |
| --- | --- |
| `campusgigs-backend/` | Java 21, Spring Boot 4.1, PostgreSQL 18, Flyway |
| `campusgigs-mobile/` | Flutter, BLoC, Dio, Hive, GetIt |

- **Backend:** controller, service, repository. Every response has the same `ApiResponse` envelope. All escrow movements go through one transactional facade that locks the rows it changes. The schema only changes through Flyway migrations.
- **Mobile:** one folder per feature, split into presentation, application, domain and data. Errors are values (`Either<Failure, T>`).

## Configuration

| Variable | Required | Meaning |
| --- | --- | --- |
| `DATABASE_URL` | yes | JDBC URL, for example `jdbc:postgresql://host:5432/campusgigs` |
| `DATABASE_USERNAME`, `DATABASE_PASSWORD` | yes | Database login |
| `JWT_SECRET` | yes | Signs access tokens, at least 32 characters |
| `JWT_ACCESS_EXPIRY_MS` | no | Access token lifetime, default 15 minutes |
| `JWT_REFRESH_EXPIRY_MS` | no | Refresh token lifetime, default 7 days |
| `ADMIN_EMAIL`, `ADMIN_PASSWORD` | no | First admin, created on startup. Password of at least 12 characters |
| `API_DOCS_ENABLED` | no | Serves the API docs, default `false` |
| `SPRING_PROFILES_ACTIVE` | no | `dev` adds demo accounts and API docs. Never use it in production |
| `PORT` | no | Default `8080` |

Docker Compose sets the database variables for you. In production, put the API behind a proxy that terminates HTTPS. The login limiter keeps its counts in memory, so it works per instance.

## Tests

```bash
cd campusgigs-backend && mvn verify                         # needs Docker, fails below 80% line coverage
cd campusgigs-mobile && flutter analyze && flutter test
```

The tests in `campusgigs-mobile/integration_test/` run on a device against a backend with the `dev` profile.

## Android release

1. Create a keystore with `keytool` and keep a backup. Without it you cannot publish updates.
2. Copy `campusgigs-mobile/android/key.properties.example` to `key.properties` and fill it in.
3. Run `flutter build appbundle --release --dart-define=BASE_URL=https://your-api`.

Without `key.properties` the build uses the debug key and cannot be published.

## License

Proprietary. All rights reserved.
