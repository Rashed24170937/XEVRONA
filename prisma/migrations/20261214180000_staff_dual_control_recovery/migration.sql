CREATE TYPE "StaffRecoveryStatus" AS ENUM ('PENDING', 'APPROVED', 'CONSUMED', 'EXPIRED');
CREATE TABLE "StaffRecoveryRequest" (
  "id" TEXT NOT NULL,
  "targetStaffId" TEXT NOT NULL,
  "requesterStaffId" TEXT NOT NULL,
  "approverStaffId" TEXT,
  "status" "StaffRecoveryStatus" NOT NULL DEFAULT 'PENDING',
  "reason" TEXT NOT NULL,
  "codeHash" TEXT,
  "attempts" INTEGER NOT NULL DEFAULT 0,
  "expiresAt" TIMESTAMP(3) NOT NULL,
  "approvedAt" TIMESTAMP(3),
  "consumedAt" TIMESTAMP(3),
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "StaffRecoveryRequest_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "StaffRecoveryRequest_targetStaffId_fkey" FOREIGN KEY ("targetStaffId") REFERENCES "Staff"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "StaffRecoveryRequest_requesterStaffId_fkey" FOREIGN KEY ("requesterStaffId") REFERENCES "Staff"("id") ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT "StaffRecoveryRequest_approverStaffId_fkey" FOREIGN KEY ("approverStaffId") REFERENCES "Staff"("id") ON DELETE SET NULL ON UPDATE CASCADE
);
CREATE INDEX "StaffRecoveryRequest_status_expiresAt_idx" ON "StaffRecoveryRequest"("status", "expiresAt");
CREATE INDEX "StaffRecoveryRequest_targetStaffId_createdAt_idx" ON "StaffRecoveryRequest"("targetStaffId", "createdAt");

CREATE UNIQUE INDEX "StaffRecoveryRequest_one_active_per_target" ON "StaffRecoveryRequest"("targetStaffId") WHERE "status" IN ('PENDING', 'APPROVED');
