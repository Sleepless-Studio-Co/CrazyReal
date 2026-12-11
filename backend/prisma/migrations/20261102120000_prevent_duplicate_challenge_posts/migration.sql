-- This script is executed manually by docker-compose before `prisma db push`.
-- On a fresh database the "Post" table does not exist yet, so the cleanup must
-- be skipped instead of failing the whole startup.
DO $$
BEGIN
  IF to_regclass('"Post"') IS NOT NULL THEN
    DELETE FROM "Post" older
    USING "Post" newer
    WHERE older."userId" = newer."userId"
      AND older."challengeId" = newer."challengeId"
      AND (
        older."createdAt" > newer."createdAt"
        OR (older."createdAt" = newer."createdAt" AND older."id" > newer."id")
      );

    CREATE UNIQUE INDEX IF NOT EXISTS "Post_userId_challengeId_key" ON "Post"("userId", "challengeId");
  END IF;
END $$;
