CREATE TABLE "OrderTrackRateLimit" (
  "key" TEXT NOT NULL,
  "windowStart" TIMESTAMP(3) NOT NULL,
  "attempts" INTEGER NOT NULL DEFAULT 0,
  CONSTRAINT "OrderTrackRateLimit_pkey" PRIMARY KEY ("key")
);

CREATE INDEX "OrderTrackRateLimit_windowStart_idx"
  ON "OrderTrackRateLimit"("windowStart");
