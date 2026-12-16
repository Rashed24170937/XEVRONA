CREATE TABLE "MobileOAuthLinkIntent" (
    "id" TEXT NOT NULL,
    "tokenHash" TEXT NOT NULL,
    "customerId" TEXT NOT NULL,
    "provider" TEXT NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "usedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "MobileOAuthLinkIntent_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX "MobileOAuthLinkIntent_tokenHash_key" ON "MobileOAuthLinkIntent"("tokenHash");
CREATE INDEX "MobileOAuthLinkIntent_customerId_createdAt_idx" ON "MobileOAuthLinkIntent"("customerId", "createdAt");
CREATE INDEX "MobileOAuthLinkIntent_expiresAt_idx" ON "MobileOAuthLinkIntent"("expiresAt");
ALTER TABLE "MobileOAuthLinkIntent" ADD CONSTRAINT "MobileOAuthLinkIntent_customerId_fkey"
FOREIGN KEY ("customerId") REFERENCES "Customer"("id") ON DELETE CASCADE ON UPDATE CASCADE;
