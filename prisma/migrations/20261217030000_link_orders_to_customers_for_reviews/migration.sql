-- Link signed-in customer orders to the account that placed them.
-- Historical orders intentionally remain unlinked: email-only backfills are not
-- safe proof of account ownership and must not grant verified-purchase status.
ALTER TABLE "Order" ADD COLUMN "customerId" TEXT;

CREATE INDEX "Order_customerId_status_idx"
  ON "Order"("customerId", "status");

ALTER TABLE "Order"
  ADD CONSTRAINT "Order_customerId_fkey"
  FOREIGN KEY ("customerId") REFERENCES "Customer"("id")
  ON DELETE SET NULL ON UPDATE CASCADE;
