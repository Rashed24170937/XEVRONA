CREATE TABLE "CustomerAddress" (
  "id" TEXT NOT NULL,
  "customerId" TEXT NOT NULL,
  "label" TEXT NOT NULL DEFAULT 'Home',
  "recipient" TEXT NOT NULL,
  "phone" TEXT NOT NULL,
  "address" TEXT NOT NULL,
  "district" TEXT NOT NULL,
  "postalCode" TEXT,
  "country" TEXT NOT NULL DEFAULT 'Bangladesh',
  "latitude" DOUBLE PRECISION,
  "longitude" DOUBLE PRECISION,
  "isDefault" BOOLEAN NOT NULL DEFAULT false,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL,
  CONSTRAINT "CustomerAddress_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "CustomerAddress_customerId_fkey" FOREIGN KEY ("customerId") REFERENCES "Customer"("id") ON DELETE CASCADE ON UPDATE CASCADE
);
CREATE INDEX "CustomerAddress_customerId_isDefault_idx" ON "CustomerAddress"("customerId", "isDefault");
INSERT INTO "CustomerAddress" ("id","customerId","label","recipient","phone","address","district","country","isDefault","updatedAt")
SELECT 'legacy_' || "id", "id", 'Home', "name", COALESCE("phone", ''), "shippingAddress", COALESCE("shippingCity", 'Unknown'), COALESCE(NULLIF("shippingCountry", ''), 'Bangladesh'), true, CURRENT_TIMESTAMP
FROM "Customer"
WHERE COALESCE("shippingAddress", '') <> '';
