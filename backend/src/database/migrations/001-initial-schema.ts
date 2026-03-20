import { MigrationInterface, QueryRunner } from 'typeorm';

export class InitialSchema1700000000000 implements MigrationInterface {
  name = 'InitialSchema1700000000000';

  public async up(queryRunner: QueryRunner): Promise<void> {
    // ── Enable UUID generation ───────────────────────────────────────────
    await queryRunner.query(`CREATE EXTENSION IF NOT EXISTS "pgcrypto"`);

    // ── users ────────────────────────────────────────────────────────────
    await queryRunner.query(`
      CREATE TABLE "users" (
        "id"           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        "firebase_uid" VARCHAR(128) NOT NULL,
        "email"        VARCHAR(255) NOT NULL,
        "display_name" VARCHAR(255),
        "fcm_token"    TEXT,
        "created_at"   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        "updated_at"   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        CONSTRAINT "uq_users_firebase_uid" UNIQUE ("firebase_uid"),
        CONSTRAINT "uq_users_email"        UNIQUE ("email")
      )
    `);

    // ── user_settings ────────────────────────────────────────────────────
    await queryRunner.query(`
      CREATE TABLE "user_settings" (
        "id"                          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        "user_id"                     UUID NOT NULL,
        "priority_escalation_days"    INT  NOT NULL DEFAULT 2,
        "auto_archive_days"           INT  NOT NULL DEFAULT 7,
        "monitoring_interval_hours"   INT  NOT NULL DEFAULT 24,
        "created_at"                  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        "updated_at"                  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        CONSTRAINT "uq_user_settings_user_id" UNIQUE ("user_id"),
        CONSTRAINT "fk_user_settings_user"
          FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE
      )
    `);

    // ── tasks ────────────────────────────────────────────────────────────
    await queryRunner.query(`
      CREATE TYPE "task_status_enum" AS ENUM (
        'TODO', 'IN_PROGRESS', 'DONE', 'ARCHIVED'
      )
    `);

    await queryRunner.query(`
      CREATE TABLE "tasks" (
        "id"          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        "user_id"     UUID NOT NULL,
        "title"       VARCHAR(500) NOT NULL,
        "description" TEXT,
        "status"      "task_status_enum" NOT NULL DEFAULT 'TODO',
        "priority"    INT NOT NULL DEFAULT 1,
        "due_date"    TIMESTAMPTZ,
        "done_at"     TIMESTAMPTZ,
        "archived_at" TIMESTAMPTZ,
        "created_at"  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        "updated_at"  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        CONSTRAINT "fk_tasks_user"
          FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE
      )
    `);

    await queryRunner.query(`CREATE INDEX "idx_tasks_user_id" ON "tasks"("user_id")`);
    await queryRunner.query(`CREATE INDEX "idx_tasks_status"  ON "tasks"("status")`);
    await queryRunner.query(`CREATE INDEX "idx_tasks_user_status" ON "tasks"("user_id", "status")`);

    // ── attachments ──────────────────────────────────────────────────────
    await queryRunner.query(`
      CREATE TABLE "attachments" (
        "id"          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        "task_id"     UUID NOT NULL,
        "user_id"     UUID NOT NULL,
        "filename"    VARCHAR(255) NOT NULL,
        "mimetype"    VARCHAR(100) NOT NULL,
        "size_bytes"  BIGINT NOT NULL,
        "storage_key" TEXT NOT NULL,
        "created_at"  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        CONSTRAINT "fk_attachments_task"
          FOREIGN KEY ("task_id") REFERENCES "tasks"("id") ON DELETE CASCADE,
        CONSTRAINT "fk_attachments_user"
          FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE
      )
    `);

    await queryRunner.query(`CREATE INDEX "idx_attachments_task_id" ON "attachments"("task_id")`);
  }

  public async down(queryRunner: QueryRunner): Promise<void> {
    await queryRunner.query(`DROP TABLE IF EXISTS "attachments"`);
    await queryRunner.query(`DROP TABLE IF EXISTS "tasks"`);
    await queryRunner.query(`DROP TYPE  IF EXISTS "task_status_enum"`);
    await queryRunner.query(`DROP TABLE IF EXISTS "user_settings"`);
    await queryRunner.query(`DROP TABLE IF EXISTS "users"`);
  }
}
