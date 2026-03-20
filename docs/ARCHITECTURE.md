# Smart Task Manager — System Architecture

## 1. High-Level Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          CLIENT LAYER                                         │
│                                                                               │
│  ┌─────────────────────────────────────────┐                                 │
│  │          Flutter Mobile App              │                                 │
│  │  ┌──────────┐ ┌──────────┐ ┌─────────┐  │                                 │
│  │  │Presentation│ │ Domain  │ │  Data   │  │                                 │
│  │  │ (Riverpod) │ │ Layer   │ │ Layer   │  │                                 │
│  │  └──────────┘ └──────────┘ └─────────┘  │                                 │
│  │         Firebase Auth SDK                │                                 │
│  │         Firebase Crashlytics             │                                 │
│  │         Firebase Messaging (FCM)         │                                 │
│  └─────────────────────────────────────────┘                                 │
└─────────────────────────────┬───────────────────────────────────────────────┘
                              │ HTTPS / REST
                              │ Firebase JWT Bearer Token
                              ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                        API GATEWAY / INGRESS                                  │
│               Nginx Ingress Controller (Kubernetes)                           │
│               Rate Limiting · TLS Termination · CORS                         │
└─────────────────────────────┬───────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                        NESTJS BACKEND (Pod / Deployment)                      │
│                                                                               │
│  ┌──────────┐  ┌──────────┐  ┌─────────────┐  ┌───────────┐  ┌──────────┐  │
│  │  Auth    │  │  Tasks   │  │    Users    │  │Attachments│  │  Notif.  │  │
│  │ Module   │  │  Module  │  │   Module   │  │  Module   │  │  Module  │  │
│  └──────────┘  └──────────┘  └─────────────┘  └───────────┘  └──────────┘  │
│                                                                               │
│  ┌─────────────────────────────────────────────────────────────────────┐     │
│  │                     Queue Module (BullMQ)                           │     │
│  │  priority-queue  │  archive-queue  │  notification-queue  │  monitoring-queue │
│  └─────────────────────────────────────────────────────────────────────┘     │
│                                                                               │
│  ┌─────────────────────────────────────────────────────────────────────┐     │
│  │           Cross-Cutting Concerns                                    │     │
│  │   Global Exception Filter · Winston Logger · Guards · Interceptors │     │
│  └─────────────────────────────────────────────────────────────────────┘     │
└──────────────┬──────────────────────────────────────┬───────────────────────┘
               │                                      │
               ▼                                      ▼
┌──────────────────────────┐          ┌───────────────────────────────────────┐
│   PostgreSQL Database     │          │              Redis                    │
│   (StatefulSet)           │          │        (BullMQ Queue Store)           │
│                           │          │        (StatefulSet)                  │
│  users                   │          └───────────────────────────────────────┘
│  tasks                   │
│  attachments             │          ┌───────────────────────────────────────┐
│  user_settings           │          │  MinIO / S3-Compatible Object Storage │
└──────────────────────────┘          │  (Attachment Files)                   │
                                      └───────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                        FIREBASE SERVICES                                      │
│     Firebase Auth (JWT Issuer)  ·  Firebase Cloud Messaging (FCM)            │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Task Lifecycle State Machine

```
           ┌──────────────────────────────────────────────────┐
           │                                                    │
           ▼                                                    │
        ┌──────┐   user action    ┌─────────────┐             │
  ─────▶│ TODO │─────────────────▶│ IN_PROGRESS │             │
        └──────┘                  └─────────────┘             │
           │                            │                      │
           │                            │ user action          │ BullMQ
           │                            ▼                      │ archive-queue
           │                         ┌──────┐                  │ (after 7 days)
           └────────────────────────▶│ DONE │──────────────────┤
                user action          └──────┘                  │
                                                               ▼
                                                         ┌──────────┐
                                                         │ ARCHIVED │
                                                         └──────────┘

State transition triggers mobile sound playback.
```

---

## 3. Queue Architecture

```
BullMQ Queues
│
├── priority-queue
│   ├── Job: escalate-priority
│   │   ├── Runs every: user-configured interval (default 2 days)
│   │   ├── Payload: { taskId, userId }
│   │   ├── On success: update task priority + enqueue notification
│   │   └── Retry: 3x with exponential backoff
│
├── archive-queue
│   ├── Job: auto-archive
│   │   ├── Scheduled: when task moves to DONE
│   │   ├── Delay: user-configured (default 7 days)
│   │   ├── Payload: { taskId, userId }
│   │   ├── On success: set status ARCHIVED + enqueue notification
│   │   └── Retry: 3x with exponential backoff
│
├── notification-queue
│   ├── Job: send-push-notification
│   │   ├── Triggered by other processors
│   │   ├── Payload: { userId, title, body, data }
│   │   ├── Sends via FCM
│   │   └── Retry: 5x with exponential backoff
│
└── monitoring-queue
    ├── Job: check-in-progress
        ├── Repeatable: every 24h per active IN_PROGRESS task
        ├── Payload: { taskId, userId }
        ├── On trigger: enqueue notification
        └── Retry: 3x with exponential backoff
```

---

## 4. Database Schema

```sql
-- users
CREATE TABLE users (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  firebase_uid VARCHAR(128) UNIQUE NOT NULL,
  email       VARCHAR(255) UNIQUE NOT NULL,
  display_name VARCHAR(255),
  fcm_token   TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- user_settings
CREATE TABLE user_settings (
  id                        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                   UUID UNIQUE NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  priority_escalation_days  INT NOT NULL DEFAULT 2,
  auto_archive_days         INT NOT NULL DEFAULT 7,
  monitoring_interval_hours INT NOT NULL DEFAULT 24,
  created_at                TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at                TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- tasks
CREATE TABLE tasks (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title        VARCHAR(500) NOT NULL,
  description  TEXT,
  status       VARCHAR(20) NOT NULL DEFAULT 'TODO'
                 CHECK (status IN ('TODO','IN_PROGRESS','DONE','ARCHIVED')),
  priority     INT NOT NULL DEFAULT 1,
  due_date     TIMESTAMPTZ,
  done_at      TIMESTAMPTZ,
  archived_at  TIMESTAMPTZ,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- attachments
CREATE TABLE attachments (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  task_id     UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  filename    VARCHAR(255) NOT NULL,
  mimetype    VARCHAR(100) NOT NULL,
  size_bytes  BIGINT NOT NULL,
  storage_key TEXT NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_tasks_user_id ON tasks(user_id);
CREATE INDEX idx_tasks_status ON tasks(status);
CREATE INDEX idx_tasks_user_status ON tasks(user_id, status);
CREATE INDEX idx_attachments_task_id ON attachments(task_id);
```

---

## 5. REST API Endpoints

### Auth
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | /api/v1/auth/register | Register / upsert user after Firebase sign-in |
| GET  | /api/v1/auth/me | Get current user profile |
| PATCH| /api/v1/auth/fcm-token | Update FCM push token |

### Tasks
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET    | /api/v1/tasks | List tasks (filter by status, priority) |
| POST   | /api/v1/tasks | Create task |
| GET    | /api/v1/tasks/:id | Get single task |
| PATCH  | /api/v1/tasks/:id | Update task |
| DELETE | /api/v1/tasks/:id | Delete task |
| PATCH  | /api/v1/tasks/:id/status | Transition task status |

### Attachments
| Method | Endpoint | Description |
|--------|----------|-------------|
| POST   | /api/v1/tasks/:id/attachments | Upload attachment (max 3, 5MB each) |
| DELETE | /api/v1/tasks/:taskId/attachments/:attachId | Delete attachment |
| GET    | /api/v1/tasks/:taskId/attachments/:attachId | Download / get signed URL |

### User Settings
| Method | Endpoint | Description |
|--------|----------|-------------|
| GET    | /api/v1/users/settings | Get user automation settings |
| PATCH  | /api/v1/users/settings | Update automation settings |

---

## 6. Flutter App Structure (Clean Architecture)

```
mobile/
├── lib/
│   ├── main.dart
│   ├── app.dart                         # MaterialApp + providers
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_colors.dart
│   │   │   ├── app_images.dart
│   │   │   ├── app_icons.dart
│   │   │   ├── app_sounds.dart
│   │   │   └── api_endpoints.dart
│   │   ├── errors/
│   │   │   ├── exceptions.dart
│   │   │   └── failures.dart
│   │   ├── network/
│   │   │   ├── dio_client.dart
│   │   │   └── interceptors/
│   │   │       ├── auth_interceptor.dart
│   │   │       └── logging_interceptor.dart
│   │   ├── theme/
│   │   │   ├── app_theme.dart
│   │   │   ├── light_theme.dart
│   │   │   └── dark_theme.dart
│   │   ├── utils/
│   │   │   ├── sound_player.dart
│   │   │   └── validators.dart
│   │   └── l10n/
│   │       ├── app_en.arb
│   │       └── app_ar.arb
│   │
│   ├── features/
│   │   ├── auth/
│   │   │   ├── data/
│   │   │   │   ├── datasources/auth_remote_datasource.dart
│   │   │   │   ├── models/user_model.dart
│   │   │   │   └── repositories/auth_repository_impl.dart
│   │   │   ├── domain/
│   │   │   │   ├── entities/user_entity.dart
│   │   │   │   ├── repositories/auth_repository.dart
│   │   │   │   └── usecases/
│   │   │   │       ├── sign_in_usecase.dart
│   │   │   │       └── sign_out_usecase.dart
│   │   │   └── presentation/
│   │   │       ├── providers/auth_provider.dart
│   │   │       └── screens/login_screen.dart
│   │   │
│   │   ├── tasks/
│   │   │   ├── data/
│   │   │   │   ├── datasources/task_remote_datasource.dart
│   │   │   │   ├── models/task_model.dart
│   │   │   │   └── repositories/task_repository_impl.dart
│   │   │   ├── domain/
│   │   │   │   ├── entities/task_entity.dart
│   │   │   │   ├── repositories/task_repository.dart
│   │   │   │   └── usecases/
│   │   │   │       ├── get_tasks_usecase.dart
│   │   │   │       ├── create_task_usecase.dart
│   │   │   │       ├── update_task_usecase.dart
│   │   │   │       ├── delete_task_usecase.dart
│   │   │   │       └── update_task_status_usecase.dart
│   │   │   └── presentation/
│   │   │       ├── providers/
│   │   │       │   ├── tasks_provider.dart
│   │   │       │   └── task_detail_provider.dart
│   │   │       └── screens/
│   │   │           ├── task_list_screen.dart
│   │   │           ├── task_detail_screen.dart
│   │   │           └── create_task_screen.dart
│   │   │
│   │   ├── notifications/
│   │   │   ├── data/
│   │   │   │   └── notification_service.dart
│   │   │   └── presentation/
│   │   │       └── providers/notification_provider.dart
│   │   │
│   │   └── settings/
│   │       ├── data/
│   │       │   ├── datasources/settings_remote_datasource.dart
│   │       │   └── models/user_settings_model.dart
│   │       ├── domain/
│   │       │   ├── entities/user_settings_entity.dart
│   │       │   └── usecases/update_settings_usecase.dart
│   │       └── presentation/
│   │           ├── providers/settings_provider.dart
│   │           └── screens/settings_screen.dart
│
├── assets/
│   ├── sounds/
│   │   ├── task_in_progress.mp3
│   │   ├── task_done.mp3
│   │   └── task_archived.mp3
│   ├── images/
│   │   └── logo.png
│   └── icons/
│       └── app_icon.png
│
├── android/
├── ios/
├── pubspec.yaml
└── fastlane/
    ├── Fastfile
    └── Appfile
```

---

## 7. Backend Folder Structure (NestJS)

```
backend/
├── src/
│   ├── main.ts
│   ├── app.module.ts
│   ├── config/
│   │   ├── app.config.ts
│   │   ├── database.config.ts
│   │   ├── redis.config.ts
│   │   ├── firebase.config.ts
│   │   └── storage.config.ts
│   │
│   ├── common/
│   │   ├── decorators/
│   │   │   └── current-user.decorator.ts
│   │   ├── filters/
│   │   │   └── http-exception.filter.ts
│   │   ├── guards/
│   │   │   └── firebase-auth.guard.ts
│   │   ├── interceptors/
│   │   │   └── logging.interceptor.ts
│   │   └── pipes/
│   │       └── validation.pipe.ts
│   │
│   ├── modules/
│   │   ├── auth/
│   │   │   ├── auth.module.ts
│   │   │   ├── auth.controller.ts
│   │   │   ├── auth.service.ts
│   │   │   └── dto/
│   │   │       ├── register-user.dto.ts
│   │   │       └── update-fcm-token.dto.ts
│   │   │
│   │   ├── users/
│   │   │   ├── users.module.ts
│   │   │   ├── users.service.ts
│   │   │   ├── users.repository.ts
│   │   │   ├── entities/
│   │   │   │   ├── user.entity.ts
│   │   │   │   └── user-settings.entity.ts
│   │   │   └── dto/
│   │   │       └── update-settings.dto.ts
│   │   │
│   │   ├── tasks/
│   │   │   ├── tasks.module.ts
│   │   │   ├── tasks.controller.ts
│   │   │   ├── tasks.service.ts
│   │   │   ├── tasks.repository.ts
│   │   │   ├── entities/
│   │   │   │   └── task.entity.ts
│   │   │   └── dto/
│   │   │       ├── create-task.dto.ts
│   │   │       ├── update-task.dto.ts
│   │   │       ├── update-task-status.dto.ts
│   │   │       └── task-filter.dto.ts
│   │   │
│   │   ├── attachments/
│   │   │   ├── attachments.module.ts
│   │   │   ├── attachments.controller.ts
│   │   │   ├── attachments.service.ts
│   │   │   ├── entities/
│   │   │   │   └── attachment.entity.ts
│   │   │   └── storage/
│   │   │       └── storage.service.ts
│   │   │
│   │   ├── notifications/
│   │   │   ├── notifications.module.ts
│   │   │   └── notifications.service.ts
│   │   │
│   │   └── queue/
│   │       ├── queue.module.ts
│   │       ├── producers/
│   │       │   └── task-queue.producer.ts
│   │       └── processors/
│   │           ├── priority.processor.ts
│   │           ├── archive.processor.ts
│   │           ├── notification.processor.ts
│   │           └── monitoring.processor.ts
│   │
│   └── database/
│       └── migrations/
│           └── 001-initial-schema.ts
│
├── .env.example
├── Dockerfile
├── docker-compose.yml
├── nest-cli.json
├── package.json
└── tsconfig.json
```

---

## 8. Deployment Architecture (Kubernetes)

```
Kubernetes Cluster
│
├── Namespace: task-manager
│
├── Deployments
│   ├── api-deployment (NestJS, 2+ replicas, HPA)
│   └── minio-deployment (1 replica)
│
├── StatefulSets
│   ├── postgres-statefulset (1 replica + PVC)
│   └── redis-statefulset   (1 replica + PVC)
│
├── Services
│   ├── api-service          (ClusterIP)
│   ├── postgres-service     (ClusterIP)
│   ├── redis-service        (ClusterIP)
│   └── minio-service        (ClusterIP)
│
├── Ingress
│   └── api-ingress          (Nginx, TLS)
│
├── ConfigMaps
│   └── api-config
│
└── Secrets
    ├── postgres-secret
    ├── firebase-secret
    └── minio-secret
```
