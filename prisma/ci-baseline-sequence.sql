CREATE SEQUENCE "Customer_xevronaId_seq"
  START WITH 271200
  INCREMENT BY 1
  NO MINVALUE
  NO MAXVALUE
  CACHE 1;

ALTER TABLE "Customer"
  ALTER COLUMN "xevronaId"
  SET DEFAULT nextval('"Customer_xevronaId_seq"'::regclass);

ALTER SEQUENCE "Customer_xevronaId_seq"
  OWNED BY "Customer"."xevronaId";
