# Smart Task Manager

A full-stack task management application built with **NestJS** (backend) and **Flutter** (mobile). It supports task creation, status tracking, file attachments, push notifications, priority escalation, and auto-archiving — with full English and Arabic localization.

## Repository Structure

```
.
├── backend/          # NestJS REST API
├── mobile/           # Flutter mobile app (iOS & Android)
├── docs/             # Architecture documentation
├── k8s/              # Kubernetes manifests
├── docker-compose.yml
└── .github/          # CI workflows
```

## Tech Stack

| Layer | Technology |
| --- | --- |
| Mobile | Flutter 3.19+, Riverpod, GoRouter, Dio |
| Backend | NestJS 10, TypeORM, PostgreSQL 16 |
| Queue | Bull / BullMQ, Redis 7 |
| Storage | MinIO (S3-compatible) |
| Auth | Firebase Authentication |
| Push notifications | Firebase Cloud Messaging |

## Quick Start (Docker)

The easiest way to run the full stack locally:

```bash
docker compose up -d
```

This starts PostgreSQL, Redis, MinIO, and the NestJS API. The API will be available at `http://localhost:3000`.

See [backend/README.md](backend/README.md) and [mobile/README.md](mobile/README.md) for individual setup instructions.

## Author

Kirellos Malak Habib — [kiromalakhabib@gmail.com](mailto:kiromalakhabib@gmail.com)
