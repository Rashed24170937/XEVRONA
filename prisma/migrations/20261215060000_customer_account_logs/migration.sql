CREATE TABLE "CustomerAccountLog" (
  "id" TEXT NOT NULL,
  "customerId" TEXT NOT NULL,
  "event" TEXT NOT NULL,
  "detail" TEXT,
  "phone" TEXT,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "CustomerAccountLog_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "CustomerAccountLog_customerId_createdAt_idx"
  ON "CustomerAccountLog"("customerId", "createdAt");

ALTER TABLE "CustomerAccountLog"
  ADD CONSTRAINT "CustomerAccountLog_customerId_fkey"
  FOREIGN KEY ("customerId") REFERENCES "Customer"("id")
  ON DELETE CASCADE ON UPDATE CASCADE;
