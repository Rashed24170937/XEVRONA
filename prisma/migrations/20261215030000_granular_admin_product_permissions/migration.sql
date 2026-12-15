ALTER TABLE "Staff"
  ADD COLUMN "canReadProducts" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "canCreateProducts" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "canEditProducts" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "canPublishProducts" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "canArchiveProducts" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "canDeleteProducts" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "canManageInventory" BOOLEAN NOT NULL DEFAULT false;

-- Preserve the access previously granted by the legacy all-or-nothing switch.
UPDATE "Staff"
SET
  "canReadProducts" = "canManageProducts",
  "canCreateProducts" = "canManageProducts",
  "canEditProducts" = "canManageProducts",
  "canPublishProducts" = "canManageProducts",
  "canArchiveProducts" = "canManageProducts",
  "canDeleteProducts" = "canManageProducts",
  "canManageInventory" = "canManageProducts";
