CREATE TABLE "MobileOAuthTicket" (
    "id" TEXT NOT NULL,
    "ticketHash" TEXT NOT NULL,
    "customerId" TEXT NOT NULL,
    "codeChallenge" TEXT NOT NULL,
    "appStateHash" TEXT NOT NULL,
    "provider" TEXT NOT NULL,
    "accountCreated" BOOLEAN NOT NULL DEFAULT false,
    "secondFactorRequired" BOOLEAN NOT NULL DEFAULT false,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "usedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "MobileOAuthTicket_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX "MobileOAuthTicket_ticketHash_key" ON "MobileOAuthTicket"("ticketHash");
CREATE INDEX "MobileOAuthTicket_expiresAt_idx" ON "MobileOAuthTicket"("expiresAt");
CREATE INDEX "MobileOAuthTicket_customerId_createdAt_idx" ON "MobileOAuthTicket"("customerId", "createdAt");
ALTER TABLE "MobileOAuthTicket" ADD CONSTRAINT "MobileOAuthTicket_customerId_fkey"
FOREIGN KEY ("customerId") REFERENCES "Customer"("id") ON DELETE CASCADE ON UPDATE CASCADE;
