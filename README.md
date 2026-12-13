# XEVRONA

**Shop the World with Quality, Choice & Convenience.**

XEVRONA is a multi-category e-commerce marketplace project with a customer storefront, shopping cart and checkout, order management, and separate staff administration portals. The current checkout and product-price model is Bangladesh-focused: canonical prices and order totals are stored in **Bangladeshi Taka (BDT / ৳)**.

- **Website:** https://xevrona.shop
- **Repository:** https://github.com/Rashed24170937/XEVRONA
- **Primary branch:** `main`

> **Project status:** The application is deployed, and its storefront and administration foundations are in place. Deployment status does not by itself mean every integration is production-ready. In particular, SSLCommerz live-payment approval, real payment processing, complete bilingual coverage, and international-marketplace readiness must be verified separately.

## Product direction

XEVRONA is designed as a **global, multi-category marketplace**, not a single-category store. The current application uses BDT as its canonical product-price currency and is being developed with English and Bengali language support in mind. A complete translation of every interface and localized international checkout are not claimed as complete.

## Current application

| Area | Implemented scope |
| --- | --- |
| Customer storefront | Home page, product and category browsing, product details, cart, checkout, and order tracking |
| Cart | Quantity editing with a maximum of 100 units, subject to available stock |
| Checkout and orders | Customer details, order creation, order status, payment status, courier and tracking information |
| Customer accounts | Email-code sign-in/account creation, profile management, profile photo upload, and optional email-based two-factor verification |
| Social sign-in | Google and Facebook OAuth flows; provider credentials must be configured |
| Admin portal | Order operations, customer/order views, profile and settings |
| Super Admin portal | Separate owner-level portal, staff management, site settings, and activity records |
| Staff access | Admin signs in with email and password, then an email verification code; Super Admin signs in with email and password |
| Product and category management | Super Admin and Admin users granted product-management permission can manage products and categories |
| Image storage | Product/category and staff/customer profile image upload using S3-compatible Neon Object Storage |
| Payments | Cash on Delivery, SSLCommerz integration, and bKash/Nagad payment-method foundations |

### Staff roles and permissions

The staff model defines two roles:

- **SUPER_ADMIN:** owner-level access to the Super Admin portal and all product/category management.
- **ADMIN:** access to the Admin portal. Product and category management is available only when the Super Admin grants the `canManageProducts` permission.

The Admin portal does not provide a Super Admin dashboard. Super Admin users can navigate to the Admin Dashboard. Admin users are not authorized to enter Super Admin routes.

### Authentication details

- **Customer:** email one-time-code sign-in; Google/Facebook sign-in is available when configured.
- **Admin:** email + password followed by a six-digit email verification code.
- **Super Admin:** email + password; the Super Admin login does not use the Admin email-OTP step.
- **Staff sessions:** signed sessions expire after 12 hours. Customer sessions expire after 30 days.
- **Customer two-factor verification:** optional additional email-code verification.

These are implementation details, not a substitute for independent security testing. Test role boundaries with separate test accounts before relying on them in production.

## Technology stack

- **Web framework:** Next.js 15
- **UI:** React 19
- **Language:** TypeScript
- **Database:** PostgreSQL
- **ORM:** Prisma 6
- **Database hosting:** Neon
- **Application hosting:** Render
- **Email delivery:** Resend
- **Object storage:** S3-compatible Neon Object Storage
- **Payment gateway integration:** SSLCommerz
- **Validation:** Zod
- **Session tokens:** jose

## Repository structure

```text
.
├── app/                 # Next.js pages, layouts, server actions and API routes
├── components/          # Storefront, customer and staff UI components
├── lib/                 # Authentication, database, email, payment and shared logic
├── prisma/
│   ├── schema.prisma    # PostgreSQL data model
│   ├── migrations/      # Database migrations
│   └── seed.ts          # Super Admin bootstrap and optional demo data
├── public/              # Static assets
├── package.json
└── render.yaml          # Render service configuration
```

There is currently **no `.env.example` file** in the repository. Create your own local `.env` file and configure the variables listed below. Never commit it.

## Requirements

- Node.js **20.9 or later** (Node.js 22 is used by the Render configuration)
- npm
- PostgreSQL database (Neon is the hosted database provider)

## Run locally

1. Clone the repository:

   ```bash
   git clone https://github.com/Rashed24170937/XEVRONA.git
   cd XEVRONA
   ```

2. Install dependencies:

   ```bash
   npm install
   ```

3. Create a local environment file named `.env` in the project root. At minimum, configure:

   ```dotenv
   DATABASE_URL="postgresql://USER:PASSWORD@HOST/DBNAME?sslmode=require"
   DIRECT_URL="postgresql://USER:PASSWORD@HOST/DBNAME?sslmode=require"
   AUTH_SECRET="replace-with-a-random-secret-at-least-32-characters-long"
   NEXT_PUBLIC_SITE_URL="http://localhost:3000"
   ```

   Add optional integration settings only when you have configured the corresponding service.

4. Generate the Prisma client and apply the repository's migrations to your development database:

   ```bash
   npx prisma generate
   npx prisma migrate deploy
   ```

   Use a separate development database. Do not run schema-push or development migrations against production without reviewing the database changes and taking an appropriate backup.

5. Start the development server:

   ```bash
   npm run dev
   ```

6. Open http://localhost:3000.

### Optional seed data

The seed script can create or update the configured Super Admin staff record and can add demo categories/products when `SEED_DEMO=true` and the product table is empty.

Configure `SUPER_ADMIN_EMAIL` and, optionally, `SUPER_ADMIN_NAME` before running:

```bash
npm run db:seed
```

The script does not create a password for the Super Admin. Do not assume that seeding alone completes the account's login setup. Keep `SEED_DEMO=false` in production unless demo content is intentionally required.

## Environment variables

The following variables are referenced by the application or its Render configuration. Some are optional and are needed only for the related integration.

| Variable | Purpose |
| --- | --- |
| `DATABASE_URL` | PostgreSQL connection string used by the application (normally Neon pooled URL) |
| `DIRECT_URL` | Direct PostgreSQL connection string for Prisma migration operations |
| `AUTH_SECRET` | Private signing and OTP-hashing secret; at least 32 characters |
| `NEXT_PUBLIC_SITE_URL` | Canonical public site URL used for redirects and payment callbacks |
| `RESEND_API_KEY` | Resend API key for transactional email; without it, development email is logged locally and production email sending fails |
| `MAIL_FROM` | Verified sender identity for outgoing email |
| `SUPER_ADMIN_EMAIL` | Email used by the seed script to create/update the Super Admin staff record |
| `SUPER_ADMIN_NAME` | Optional display name used by the seed script |
| `SEED_DEMO` | Set to `true` to insert demo categories/products when the product table is empty; otherwise keep `false` |
| `ORDER_NOTIFY_EMAIL` | Optional order-notification recipient if enabled by the deployment configuration |
| `SSLCZ_STORE_ID` | SSLCommerz merchant store ID |
| `SSLCZ_STORE_PASSWORD` | SSLCommerz merchant store password |
| `SSLCZ_LIVE` | Set to `true` only after live merchant approval and production verification; `false` selects sandbox |
| `NEON_STORAGE_ENDPOINT` | S3-compatible object-storage endpoint for uploaded images |
| `NEON_STORAGE_BUCKET` | Object-storage bucket name |
| `NEON_STORAGE_ACCESS_KEY_ID` | Object-storage access key ID |
| `NEON_STORAGE_SECRET_ACCESS_KEY` | Object-storage secret access key |
| `NEON_STORAGE_REGION` | Object-storage region |
| `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` | Optional Google OAuth credentials |
| `FACEBOOK_APP_ID`, `FACEBOOK_APP_SECRET` | Optional Facebook OAuth credentials |

Never commit real credentials, database URLs, API keys, OAuth secrets, or `.env` files to Git. Configure production secrets through the hosting provider's secret/environment-variable settings.

## Database and pricing

The Prisma schema models staff, customers, OTP records, categories, products, orders, order items, payment details, site settings, and administrative audit logs.

Product prices and order totals are stored as integer amounts. The current checkout uses **BDT (৳)**. International currency conversion, country-specific pricing, and localized tax/shipping calculations are not implemented merely by changing the display currency; they require explicit business logic and testing.

## Deployment

The repository includes a `render.yaml` configuration for a Render web service. The current deployment architecture uses:

1. **GitHub** — source repository and deployment source.
2. **Neon** — managed PostgreSQL database and S3-compatible object storage.
3. **Render** — Next.js application hosting.
4. **Resend** — transactional email delivery.
5. **SSLCommerz** — payment gateway integration, subject to merchant approval and provider availability.

The Render build command runs dependency installation, Prisma client generation, database migrations, and the Next.js production build. Review migrations before merging schema changes to the production branch.

Before deploying:

- Configure `DATABASE_URL`, `DIRECT_URL`, and a strong `AUTH_SECRET`.
- Configure the public site URL and verified Resend sender.
- Configure object-storage credentials if image uploads are required.
- Configure Google/Facebook OAuth credentials only if those sign-in options should be active.
- Keep demo seeding disabled in production.
- Verify staff role permissions using separate Admin and Super Admin test accounts.
- Test checkout and order handling in a non-production environment.
- Configure the production domain and HTTPS.

### SSLCommerz status

The application contains SSLCommerz initialization and server-side payment-validation code. The Render configuration currently selects **sandbox mode** (`SSLCZ_LIVE=false`). A successful deployment does not prove that the payment provider is reachable or that live payments are enabled. Do not switch to live mode until the merchant account is approved, live credentials are installed securely, and payment callbacks and amount/currency validation have been tested.

## Security and operational checklist

- [ ] Keep secrets and production data out of source control.
- [ ] Use HTTPS in production.
- [ ] Verify authorization on every protected page, server action, and API route.
- [ ] Test that Admin accounts cannot access Super Admin pages or actions.
- [ ] Grant product-management access only to Admin members who need it.
- [ ] Test OTP expiry, attempt limits, and request throttling.
- [ ] Validate product prices, stock, order totals, and payment status on the server.
- [ ] Verify payment notifications with the gateway before marking orders as paid.
- [ ] Keep demo data disabled in production.
- [ ] Configure database backups and test recovery.
- [ ] Review privacy, returns, shipping, and terms policies before accepting real orders.
- [ ] Test image upload limits and storage permissions.

## Roadmap and items requiring further verification

The following should not be interpreted as completed production capabilities:

- Complete English/Bengali translation coverage across every page and message.
- International shipping, localized checkout, and multi-currency pricing/conversion.
- Courier-provider API integrations.
- Product reviews and discount/coupon workflows.
- Broader automated unit, integration, and end-to-end test coverage.
- Production monitoring, alerting, and operational reporting.
- Full end-to-end verification of image uploads, social sign-in, payment callbacks, and staff access boundaries.

## Available scripts

| Command | Description |
| --- | --- |
| `npm run dev` | Start the local development server |
| `npm run build` | Create a production build |
| `npm start` | Start the production server |
| `npm test` | Run the Node.js test files in `tests/*.test.ts` |
| `npm run db:push` | Push the Prisma schema directly to the configured database; use cautiously and not as a substitute for reviewed production migrations |
| `npm run db:seed` | Run the Prisma seed script |

## Project changes

The project owner maintains the `main` branch. Review database/schema changes before deployment, keep credentials private, and verify production behavior after each deployment. Do not use production customer data for development or testing.

## License

**Proprietary — All Rights Reserved.**

The XEVRONA source code and associated project materials are proprietary. No permission is granted to copy, modify, distribute, publish, sublicense, or use this software or its materials without prior written permission from the rights holder, except where applicable law expressly permits otherwise.

See the [`LICENSE`](./LICENSE) file for the full notice. This notice does not replace any separate written agreement or applicable legal requirements.
