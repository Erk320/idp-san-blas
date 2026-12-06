-- CreateTable
CREATE TABLE "comment_reads" (
    "user_id" UUID NOT NULL,
    "target_type" "CommentTarget" NOT NULL,
    "target_id" TEXT NOT NULL,
    "last_read_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "comment_reads_pkey" PRIMARY KEY ("user_id","target_type","target_id")
);

-- AddForeignKey
ALTER TABLE "comment_reads" ADD CONSTRAINT "comment_reads_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE;

