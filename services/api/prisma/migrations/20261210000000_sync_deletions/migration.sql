-- CreateTable
CREATE TABLE "sync_deletions" (
    "id" SERIAL NOT NULL,
    "entity" TEXT NOT NULL,
    "entity_id" TEXT NOT NULL,
    "deleted_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "sync_deletions_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "sync_deletions_deleted_at_idx" ON "sync_deletions"("deleted_at");

