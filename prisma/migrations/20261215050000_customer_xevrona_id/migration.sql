CREATE SEQUENCE "Customer_xevronaId_seq"
  START WITH 271200
  INCREMENT BY 1
  NO MINVALUE
  NO MAXVALUE
  CACHE 1;

ALTER TABLE "Customer"
  ADD COLUMN "xevronaId" INTEGER;

ALTER TABLE "Customer"
  ALTER COLUMN "xevronaId"
  SET DEFAULT nextval('"Customer_xevronaId_seq"'::regclass);

ALTER SEQUENCE "Customer_xevronaId_seq"
  OWNED BY "Customer"."xevronaId";

CREATE UNIQUE INDEX "Customer_xevronaId_key"
  ON "Customer"("xevronaId");
