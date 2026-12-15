-- AlterTable
ALTER TABLE "Conversation" ADD COLUMN     "lastMessageAt" TIMESTAMP(3);

-- AlterTable
ALTER TABLE "RefreshToken" ADD COLUMN     "revokedAt" TIMESTAMP(3);

-- CreateIndex
CREATE INDEX "Friendship_friendId_idx" ON "Friendship"("friendId");

-- CreateIndex
CREATE INDEX "Participant_conversationId_idx" ON "Participant"("conversationId");

-- CreateIndex
CREATE INDEX "Post_challengeId_createdAt_idx" ON "Post"("challengeId", "createdAt");

-- CreateIndex
CREATE INDEX "RefreshToken_userId_idx" ON "RefreshToken"("userId");

-- CreateIndex
CREATE INDEX "UpVote_postId_idx" ON "UpVote"("postId");


-- Backfill: dernière activité des conversations existantes.
UPDATE "Conversation" c
SET "lastMessageAt" = m.last
FROM (SELECT "conversationId", MAX("createdAt") AS last FROM "Message" GROUP BY "conversationId") m
WHERE m."conversationId" = c.id AND c."lastMessageAt" IS NULL;
