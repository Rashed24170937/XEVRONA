CREATE TABLE "CustomerAccountDeletionChallenge" (
  "id" TEXT NOT NULL,
  "customerId" TEXT NOT NULL,
  "codeHash" TEXT NOT NULL,
  "expiresAt" TIMESTAMP(3) NOT NULL,
  "attempts" INTEGER NOT NULL DEFAULT 0,
  "used" BOOLEAN NOT NULL DEFAULT false,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "CustomerAccountDeletionChallenge_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "CustomerAccountDeletionChallenge_customerId_createdAt_idx"
  ON "CustomerAccountDeletionChallenge"("customerId", "createdAt");
CREATE INDEX "CustomerAccountDeletionChallenge_expiresAt_idx"
  ON "CustomerAccountDeletionChallenge"("expiresAt");
ALTER TABLE "CustomerAccountDeletionChallenge"
  ADD CONSTRAINT "CustomerAccountDeletionChallenge_customerId_fkey"
  FOREIGN KEY ("customerId") REFERENCES "Customer"("id")
  ON DELETE CASCADE ON UPDATE CASCADE;
