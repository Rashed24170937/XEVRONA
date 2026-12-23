ALTER TABLE "Staff"
  ADD COLUMN "canReadOrders" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "canManageOrders" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "canReadCustomers" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "canManageAnnouncements" BOOLEAN NOT NULL DEFAULT false;
