/**
 * Seed script — populates the database with realistic test data.
 *
 * Usage (after DB is running):
 *   npx ts-node -r tsconfig-paths/register src/database/seed.ts
 *
 * It is fully idempotent: running it twice produces the same state.
 */
import 'reflect-metadata';
import { DataSource } from 'typeorm';
import * as dotenv from 'dotenv';

dotenv.config();

// ── Inline entity definitions to avoid circular imports ──────────────────────

const AppDataSource = new DataSource({
  type: 'postgres',
  host: process.env.DB_HOST ?? 'localhost',
  port: parseInt(process.env.DB_PORT ?? '5432', 10),
  database: process.env.DB_NAME ?? 'task_manager',
  username: process.env.DB_USER ?? 'postgres',
  password: process.env.DB_PASSWORD ?? 'changeme',
  synchronize: false,
  logging: false,
});

// ── Seed data ─────────────────────────────────────────────────────────────────

const TEST_USER = {
  firebase_uid: 'test-firebase-uid-001',
  email: 'testuser@example.com',
  display_name: 'Test User',
  fcm_token: 'fake-fcm-token-for-testing',
};

const TASKS = [
  {
    title: 'Set up CI/CD pipeline',
    description: 'Configure GitHub Actions for automated testing and deployment.',
    status: 'TODO',
    priority: 8,
    due_date: daysFromNow(3),
  },
  {
    title: 'Write API documentation',
    description: 'Document all REST endpoints with request/response examples.',
    status: 'TODO',
    priority: 5,
    due_date: daysFromNow(7),
  },
  {
    title: 'Implement Firebase Auth',
    description: 'Integrate Firebase Authentication in the NestJS backend.',
    status: 'IN_PROGRESS',
    priority: 9,
    due_date: daysFromNow(1),
  },
  {
    title: 'Design database schema',
    description: 'Create ERD and migration scripts for PostgreSQL.',
    status: 'IN_PROGRESS',
    priority: 7,
  },
  {
    title: 'Build Flutter task list screen',
    description: 'Implement the main task list with filtering and sorting.',
    status: 'DONE',
    priority: 6,
    done_at: daysFromNow(-1),
  },
  {
    title: 'Configure Docker Compose',
    description: 'Set up local development environment with Docker.',
    status: 'DONE',
    priority: 4,
    done_at: daysFromNow(-3),
  },
  {
    title: 'Initial project setup',
    description: 'Created NestJS app, Flutter project, and repo structure.',
    status: 'ARCHIVED',
    priority: 1,
    done_at: daysFromNow(-10),
    archived_at: daysFromNow(-3),
  },
  {
    title: 'Add BullMQ job queues',
    description: 'Implement priority escalation, auto-archive, and monitoring queues.',
    status: 'TODO',
    priority: 10,
    due_date: daysFromNow(2),
  },
];

function daysFromNow(days: number): Date {
  const d = new Date();
  d.setDate(d.getDate() + days);
  return d;
}

// ── Runner ────────────────────────────────────────────────────────────────────

async function seed() {
  await AppDataSource.initialize();
  console.log('✔  Connected to database');

  const queryRunner = AppDataSource.createQueryRunner();
  await queryRunner.connect();
  await queryRunner.startTransaction();

  try {
    // ── Upsert user ──────────────────────────────────────────────────────
    const existingUser = await queryRunner.query(
      `SELECT id FROM users WHERE firebase_uid = $1`,
      [TEST_USER.firebase_uid],
    );

    let userId: string;
    if (existingUser.length > 0) {
      userId = existingUser[0].id;
      await queryRunner.query(
        `UPDATE users SET email=$1, display_name=$2, fcm_token=$3, updated_at=NOW()
         WHERE id=$4`,
        [TEST_USER.email, TEST_USER.display_name, TEST_USER.fcm_token, userId],
      );
      console.log(`✔  User upserted (existing): ${userId}`);
    } else {
      const result = await queryRunner.query(
        `INSERT INTO users (firebase_uid, email, display_name, fcm_token)
         VALUES ($1,$2,$3,$4)
         RETURNING id`,
        [TEST_USER.firebase_uid, TEST_USER.email, TEST_USER.display_name, TEST_USER.fcm_token],
      );
      userId = result[0].id;
      console.log(`✔  User created: ${userId}`);
    }

    // ── Upsert user settings ─────────────────────────────────────────────
    const existingSettings = await queryRunner.query(
      `SELECT id FROM user_settings WHERE user_id = $1`,
      [userId],
    );
    if (existingSettings.length === 0) {
      await queryRunner.query(
        `INSERT INTO user_settings (user_id, priority_escalation_days, auto_archive_days, monitoring_interval_hours)
         VALUES ($1, 2, 7, 24)`,
        [userId],
      );
      console.log('✔  User settings created');
    } else {
      console.log('✔  User settings already exist');
    }

    // ── Delete existing test tasks (clean slate) ─────────────────────────
    const deleted = await queryRunner.query(
      `DELETE FROM tasks WHERE user_id = $1 RETURNING id`,
      [userId],
    );
    console.log(`✔  Cleared ${deleted.length} existing tasks`);

    // ── Insert tasks ─────────────────────────────────────────────────────
    for (const task of TASKS) {
      const result = await queryRunner.query(
        `INSERT INTO tasks (user_id, title, description, status, priority, due_date, done_at, archived_at)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8)
         RETURNING id`,
        [
          userId,
          task.title,
          task.description ?? null,
          task.status,
          task.priority,
          (task as any).due_date ?? null,
          (task as any).done_at ?? null,
          (task as any).archived_at ?? null,
        ],
      );
      console.log(`  ✔  Task [${task.status.padEnd(11)}] P${task.priority}: ${task.title}`);

      // Add a fake attachment to the first IN_PROGRESS task
      if (task.status === 'IN_PROGRESS' && task.priority === 9) {
        await queryRunner.query(
          `INSERT INTO attachments (task_id, user_id, filename, mimetype, size_bytes, storage_key)
           VALUES ($1,$2,$3,$4,$5,$6)`,
          [
            result[0].id,
            userId,
            'firebase-auth-spec.pdf',
            'application/pdf',
            204800,
            `${userId}/seed-attachment-firebase-spec.pdf`,
          ],
        );
        console.log('    ✔  Attachment seeded for this task');
      }
    }

    await queryRunner.commitTransaction();
    console.log('\n✅  Seed complete!');
    console.log(`\n  User ID    : ${userId}`);
    console.log(`  Firebase UID: ${TEST_USER.firebase_uid}`);
    console.log(`  Email       : ${TEST_USER.email}\n`);
  } catch (err) {
    await queryRunner.rollbackTransaction();
    console.error('❌  Seed failed:', err);
    process.exit(1);
  } finally {
    await queryRunner.release();
    await AppDataSource.destroy();
  }
}

seed();
