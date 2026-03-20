/**
 * E2E tests for the Tasks API.
 *
 * These tests run against a real PostgreSQL + Redis instance.
 * Use docker-compose.yml to spin them up before running:
 *   docker compose up -d postgres redis
 *   npm run test:e2e
 *
 * Firebase auth is bypassed via a TestFirebaseAuthGuard.
 */
import { Test, TestingModule } from '@nestjs/testing';
import {
  INestApplication,
  ValidationPipe,
  ExecutionContext,
  CanActivate,
} from '@nestjs/common';
import * as request from 'supertest';
import { DataSource } from 'typeorm';
import { AppModule } from '../src/app.module';
import { FirebaseAuthGuard } from '../src/common/guards/firebase-auth.guard';
import { TaskStatus } from '../src/modules/tasks/entities/task.entity';

// ── Stub guard — injects a fake user without calling Firebase ────────────────

const FAKE_USER = {
  id: 'e2e-user-uuid',
  firebaseUid: 'e2e-firebase-uid',
  email: 'e2e@test.com',
  displayName: 'E2E Test User',
  fcmToken: null,
};

class TestAuthGuard implements CanActivate {
  canActivate(ctx: ExecutionContext): boolean {
    ctx.switchToHttp().getRequest().user = FAKE_USER;
    return true;
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

async function seedE2EUser(dataSource: DataSource): Promise<void> {
  await dataSource.query(`
    INSERT INTO users (id, firebase_uid, email, display_name)
    VALUES ($1,$2,$3,$4)
    ON CONFLICT (firebase_uid) DO NOTHING
  `, [FAKE_USER.id, FAKE_USER.firebaseUid, FAKE_USER.email, FAKE_USER.displayName]);

  await dataSource.query(`
    INSERT INTO user_settings (user_id)
    VALUES ($1)
    ON CONFLICT (user_id) DO NOTHING
  `, [FAKE_USER.id]);
}

async function cleanupE2ETasks(dataSource: DataSource): Promise<void> {
  await dataSource.query(`DELETE FROM tasks WHERE user_id = $1`, [FAKE_USER.id]);
}

// ── Suite ─────────────────────────────────────────────────────────────────────

describe('Tasks API (e2e)', () => {
  let app: INestApplication;
  let dataSource: DataSource;

  beforeAll(async () => {
    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    })
      .overrideGuard(FirebaseAuthGuard)
      .useClass(TestAuthGuard)
      .compile();

    app = moduleFixture.createNestApplication();
    app.useGlobalPipes(
      new ValidationPipe({ whitelist: true, transform: true }),
    );
    await app.init();

    dataSource = moduleFixture.get(DataSource);
    await seedE2EUser(dataSource);
  });

  afterAll(async () => {
    await cleanupE2ETasks(dataSource);
    await app.close();
  });

  afterEach(async () => {
    await cleanupE2ETasks(dataSource);
  });

  // ── POST /tasks ────────────────────────────────────────────────────────────

  describe('POST /api/v1/tasks', () => {
    it('creates a task with all fields', async () => {
      const res = await request(app.getHttpServer())
        .post('/api/v1/tasks')
        .send({
          title: 'E2E Task',
          description: 'Created in e2e test',
          priority: 5,
          dueDate: new Date(Date.now() + 86400000).toISOString(),
        })
        .expect(201);

      expect(res.body).toMatchObject({
        title: 'E2E Task',
        description: 'Created in e2e test',
        status: 'TODO',
        priority: 5,
      });
      expect(res.body.id).toBeDefined();
    });

    it('rejects missing title', async () => {
      await request(app.getHttpServer())
        .post('/api/v1/tasks')
        .send({ priority: 3 })
        .expect(400);
    });

    it('rejects priority out of range', async () => {
      await request(app.getHttpServer())
        .post('/api/v1/tasks')
        .send({ title: 'Bad priority', priority: 11 })
        .expect(400);
    });
  });

  // ── GET /tasks ─────────────────────────────────────────────────────────────

  describe('GET /api/v1/tasks', () => {
    beforeEach(async () => {
      await dataSource.query(`
        INSERT INTO tasks (user_id, title, status, priority)
        VALUES
          ($1, 'Alpha', 'TODO', 3),
          ($1, 'Beta', 'IN_PROGRESS', 7),
          ($1, 'Gamma', 'DONE', 2)
      `, [FAKE_USER.id]);
    });

    it('returns all tasks for user', async () => {
      const res = await request(app.getHttpServer())
        .get('/api/v1/tasks')
        .expect(200);

      expect(res.body.total).toBe(3);
      expect(res.body.items).toHaveLength(3);
    });

    it('filters by status', async () => {
      const res = await request(app.getHttpServer())
        .get('/api/v1/tasks?status=TODO')
        .expect(200);

      expect(res.body.total).toBe(1);
      expect(res.body.items[0].title).toBe('Alpha');
    });

    it('paginates results', async () => {
      const res = await request(app.getHttpServer())
        .get('/api/v1/tasks?limit=2&page=1')
        .expect(200);

      expect(res.body.items).toHaveLength(2);
      expect(res.body.limit).toBe(2);
    });
  });

  // ── PATCH /tasks/:id/status ────────────────────────────────────────────────

  describe('PATCH /api/v1/tasks/:id/status', () => {
    let taskId: string;

    beforeEach(async () => {
      const result = await dataSource.query(`
        INSERT INTO tasks (user_id, title, status, priority)
        VALUES ($1, 'Transition Task', 'TODO', 5)
        RETURNING id
      `, [FAKE_USER.id]);
      taskId = result[0].id;
    });

    it('transitions TODO → IN_PROGRESS', async () => {
      const res = await request(app.getHttpServer())
        .patch(`/api/v1/tasks/${taskId}/status`)
        .send({ status: TaskStatus.IN_PROGRESS })
        .expect(200);

      expect(res.body.status).toBe('IN_PROGRESS');
    });

    it('rejects invalid transition TODO → DONE', async () => {
      await request(app.getHttpServer())
        .patch(`/api/v1/tasks/${taskId}/status`)
        .send({ status: TaskStatus.DONE })
        .expect(400);
    });

    it('full lifecycle: TODO → IN_PROGRESS → DONE', async () => {
      await request(app.getHttpServer())
        .patch(`/api/v1/tasks/${taskId}/status`)
        .send({ status: 'IN_PROGRESS' })
        .expect(200);

      const res = await request(app.getHttpServer())
        .patch(`/api/v1/tasks/${taskId}/status`)
        .send({ status: 'DONE' })
        .expect(200);

      expect(res.body.status).toBe('DONE');
      expect(res.body.doneAt).not.toBeNull();
    });
  });

  // ── DELETE /tasks/:id ──────────────────────────────────────────────────────

  describe('DELETE /api/v1/tasks/:id', () => {
    it('deletes task and returns 204', async () => {
      const result = await dataSource.query(`
        INSERT INTO tasks (user_id, title, status, priority)
        VALUES ($1, 'To Delete', 'TODO', 1)
        RETURNING id
      `, [FAKE_USER.id]);
      const taskId = result[0].id;

      await request(app.getHttpServer())
        .delete(`/api/v1/tasks/${taskId}`)
        .expect(204);

      const check = await dataSource.query(
        `SELECT id FROM tasks WHERE id = $1`,
        [taskId],
      );
      expect(check).toHaveLength(0);
    });

    it('returns 404 for non-existent task', async () => {
      await request(app.getHttpServer())
        .delete('/api/v1/tasks/00000000-0000-0000-0000-000000000000')
        .expect(404);
    });
  });

  // ── GET /api/v1/auth/settings ──────────────────────────────────────────────

  describe('GET /api/v1/auth/settings', () => {
    it('returns default user settings', async () => {
      const res = await request(app.getHttpServer())
        .get('/api/v1/auth/settings')
        .expect(200);

      expect(res.body).toMatchObject({
        priorityEscalationDays: 2,
        autoArchiveDays: 7,
        monitoringIntervalHours: 24,
      });
    });
  });

  describe('PATCH /api/v1/auth/settings', () => {
    it('updates automation intervals', async () => {
      const res = await request(app.getHttpServer())
        .patch('/api/v1/auth/settings')
        .send({ autoArchiveDays: 14, priorityEscalationDays: 3 })
        .expect(200);

      expect(res.body.autoArchiveDays).toBe(14);
      expect(res.body.priorityEscalationDays).toBe(3);
    });

    it('rejects invalid interval (0 days)', async () => {
      await request(app.getHttpServer())
        .patch('/api/v1/auth/settings')
        .send({ autoArchiveDays: 0 })
        .expect(400);
    });
  });
});
