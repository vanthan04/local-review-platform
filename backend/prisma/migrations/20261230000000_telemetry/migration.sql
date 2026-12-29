-- Neither table refers to a user: they hold only a random ID of the installation.
CREATE TABLE "analytics_events" (
    "id" UUID NOT NULL,
    "install_id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "properties" JSONB,
    "platform" TEXT NOT NULL,
    "app_version" TEXT NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "analytics_events_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "error_reports" (
    "id" UUID NOT NULL,
    "install_id" UUID NOT NULL,
    "type" TEXT NOT NULL,
    "stack" TEXT NOT NULL,
    "platform" TEXT NOT NULL,
    "app_version" TEXT NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "error_reports_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "analytics_events_created_at_idx" ON "analytics_events"("created_at");
CREATE INDEX "analytics_events_name_created_at_idx" ON "analytics_events"("name", "created_at");
CREATE INDEX "error_reports_created_at_idx" ON "error_reports"("created_at");
