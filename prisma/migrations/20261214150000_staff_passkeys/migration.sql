CREATE TYPE "StaffPortal" AS ENUM ('ADMIN', 'SUPER');
CREATE TYPE "StaffWebAuthnPurpose" AS ENUM ('REGISTRATION', 'AUTHENTICATION', 'STEP_UP');

CREATE TABLE "StaffPasskey" (
  "id" TEXT NOT NULL,
  "staffId" TEXT NOT NULL,
  "credentialId" TEXT NOT NULL,
  "publicKey" BYTEA NOT NULL,
  "counter" INTEGER NOT NULL DEFAULT 0,
  "transports" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
  "deviceType" TEXT,
  "backedUp" BOOLEAN NOT NULL DEFAULT false,
  "name" TEXT NOT NULL DEFAULT 'Passkey',
  "lastUsedAt" TIMESTAMP(3),
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "StaffPasskey_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "StaffWebAuthnChallenge" (
  "id" TEXT NOT NULL,
  "staffId" TEXT NOT NULL,
  "challenge" TEXT NOT NULL,
  "portal" "StaffPortal" NOT NULL,
  "purpose" "StaffWebAuthnPurpose" NOT NULL,
  "attempts" INTEGER NOT NULL DEFAULT 0,
  "usedAt" TIMESTAMP(3),
  "expiresAt" TIMESTAMP(3) NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "StaffWebAuthnChallenge_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "StaffPasskey_credentialId_key" ON "StaffPasskey"("credentialId");
CREATE INDEX "StaffPasskey_staffId_createdAt_idx" ON "StaffPasskey"("staffId", "createdAt");
CREATE INDEX "StaffWebAuthnChallenge_staffId_portal_purpose_createdAt_idx"
  ON "StaffWebAuthnChallenge"("staffId", "portal", "purpose", "createdAt");
CREATE INDEX "StaffWebAuthnChallenge_expiresAt_idx" ON "StaffWebAuthnChallenge"("expiresAt");

ALTER TABLE "StaffPasskey"
  ADD CONSTRAINT "StaffPasskey_staffId_fkey"
  FOREIGN KEY ("staffId") REFERENCES "Staff"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "StaffWebAuthnChallenge"
  ADD CONSTRAINT "StaffWebAuthnChallenge_staffId_fkey"
  FOREIGN KEY ("staffId") REFERENCES "Staff"("id") ON DELETE CASCADE ON UPDATE CASCADE;
