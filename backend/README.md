# Smart Task Manager — Backend

REST API for the Smart Task Manager application, built with **NestJS**, **PostgreSQL**, **Redis**, and **MinIO**.

## Features

- Firebase Authentication (JWT verification via Firebase Admin SDK)
- Task CRUD with status transitions, priority management, and due dates
- File attachments (images, PDFs, audio) stored in MinIO with pre-signed download URLs
- Background job queue (Bull/BullMQ + Redis) for:
  - Priority escalation — automatically bumps task priority after N days without progress
  - Auto-archiving — archives completed tasks after N days
  - In-progress monitoring — sends push notification reminders
- Push notifications via Firebase Cloud Messaging
- Per-user configurable automation settings
- Rate limiting, Helmet security headers, structured logging (pino)

## Requirements

- Node.js 20+
- PostgreSQL 16
- Redis 7
- MinIO (or any S3-compatible storage)
- A Firebase project with a service account

## Environment Variables

Copy `.env.example` to `.env.development` (for local dev) and fill in the values:

```bash
cp .env.example .env.development
```

| Variable | Description |
| --- | --- |
| `DB_HOST` | PostgreSQL host |
| `DB_PORT` | PostgreSQL port |
| `DB_NAME` | Database name |
| `DB_USER` | Database user |
| `DB_PASSWORD` | Database password |
| `REDIS_HOST` | Redis host |
| `REDIS_PORT` | Redis port |
| `REDIS_PASSWORD` | Redis password (optional) |
| `FIREBASE_PROJECT_ID` | Firebase project ID |
| `FIREBASE_CLIENT_EMAIL` | Firebase service account email |
| `FIREBASE_PRIVATE_KEY` | Firebase service account private key |
| `STORAGE_ENDPOINT` | MinIO / S3 endpoint URL |
| `STORAGE_REGION` | Storage region |
| `STORAGE_ACCESS_KEY` | Storage access key |
| `STORAGE_SECRET_KEY` | Storage secret key |
| `STORAGE_BUCKET` | Bucket name for attachments |
| `THROTTLE_TTL` | Rate limit window in seconds |
| `THROTTLE_LIMIT` | Max requests per window |

## Running Locally

### With Docker (recommended)

Start all dependencies from the root of the repository:

```bash
docker compose up -d postgres redis minio
```

Then run the API in watch mode:

```bash
npm install
npm run start:dev
```

### Without Docker

Make sure PostgreSQL, Redis, and MinIO are running, then:

```bash
npm install
npm run start:dev
```

The API will be available at `http://localhost:3000/api/v1`.

## Available Scripts

| Script | Description |
| --- | --- |
| `npm run start:dev` | Start in watch mode (development) |
| `npm run build` | Compile TypeScript to `dist/` |
| `npm run start` | Run compiled build |
| `npm test` | Run unit tests |
| `npm run test:cov` | Run unit tests with coverage |
| `npm run test:e2e` | Run end-to-end tests |
| `npm run lint` | Lint and auto-fix |
| `npm run migration:run` | Run pending TypeORM migrations |
| `npm run migration:revert` | Revert last migration |

## Project Structure

```
src/
├── main.ts                   # App entry point
├── app.module.ts
├── config/                   # Configuration (database, redis, storage, firebase)
├── database/
│   ├── migrations/           # TypeORM migrations
│   └── seed.ts               # Development seed data
├── common/
│   ├── decorators/           # @CurrentUser, @Public
│   ├── filters/              # Global exception filter
│   └── guards/               # Firebase auth guard
└── modules/
    ├── auth/                 # Registration, settings, account deletion
    ├── users/                # User entity and settings entity
    ├── tasks/                # Task CRUD and status transitions
    ├── attachments/          # File upload and pre-signed URL generation
    ├── notifications/        # FCM push notification service
    └── queue/                # Bull processors and job producers
```

## API Overview

All routes are prefixed with `/api/v1` and require a Firebase ID token in the `Authorization: Bearer <token>` header unless marked public.

| Method | Path | Description |
| --- | --- | --- |
| `POST` | `/auth/register` | Register or sync user from Firebase |
| `GET` | `/auth/settings` | Get user automation settings |
| `PATCH` | `/auth/settings` | Update user automation settings |
| `DELETE` | `/auth/me` | Delete account and all data |
| `GET` | `/tasks` | List tasks (filterable by status/priority) |
| `POST` | `/tasks` | Create a task |
| `PATCH` | `/tasks/:id` | Update task fields |
| `PATCH` | `/tasks/:id/status` | Transition task status |
| `DELETE` | `/tasks/:id` | Delete a task |
| `DELETE` | `/tasks` | Delete all tasks for the current user |
| `POST` | `/tasks/:taskId/attachments` | Upload an attachment |
| `GET` | `/tasks/:taskId/attachments/:id` | Get pre-signed download URL |
| `DELETE` | `/tasks/:taskId/attachments/:id` | Delete an attachment |
