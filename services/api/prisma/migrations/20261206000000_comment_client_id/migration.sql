-- AlterTable
ALTER TABLE "comments" ADD COLUMN     "client_id" UUID;

-- CreateIndex
CREATE UNIQUE INDEX "comments_user_id_client_id_key" ON "comments"("user_id", "client_id");

