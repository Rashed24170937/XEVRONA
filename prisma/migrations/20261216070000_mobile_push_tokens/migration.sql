CREATE TABLE "MobilePushToken" (
  "id" TEXT NOT NULL,
  "token" TEXT NOT NULL,
  "platform" TEXT NOT NULL,
  "customerId" TEXT,
  "staffId" TEXT,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL,
  "lastSeenAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "MobilePushToken_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "MobilePushToken_owner_check" CHECK (
    (("customerId" IS NOT NULL)::integer + ("staffId" IS NOT NULL)::integer) = 1
  )
);
CREATE UNIQUE INDEX "MobilePushToken_token_key" ON "MobilePushToken"("token");
CREATE INDEX "MobilePushToken_customerId_lastSeenAt_idx" ON "MobilePushToken"("customerId", "lastSeenAt");
CREATE INDEX "MobilePushToken_staffId_lastSeenAt_idx" ON "MobilePushToken"("staffId", "lastSeenAt");
ALTER TABLE "MobilePushToken" ADD CONSTRAINT "MobilePushToken_customerId_fkey"
  FOREIGN KEY ("customerId") REFERENCES "Customer"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "MobilePushToken" ADD CONSTRAINT "MobilePushToken_staffId_fkey"
  FOREIGN KEY ("staffId") REFERENCES "Staff"("id") ON DELETE CASCADE ON UPDATE CASCADE;
