# XEVRONA

**A modern, multi-category e-commerce marketplace**

XEVRONA is an e-commerce platform project designed around a clean shopping experience, reliable order management, and role-based administration. The current application is focused on the Bangladesh market, with product prices maintained in **Bangladeshi Taka (BDT / ৳)**.

- **Website:** https://xevrona.shop
- **Repository:** https://github.com/Rashed24170937/XEVRONA
- **Primary branch:** `main`

> **Project status:** The repository contains the storefront, checkout, staff administration, and supporting backend foundations. A successful production deployment, live payment approval, and full international-marketplace readiness should be verified separately before launch.

## Product direction

XEVRONA is intended to grow as a multi-category marketplace rather than a single-category store. The interface is planned to support **English and বাংলা**, while keeping BDT as the canonical product-price currency.

## Current application areas

| Area | Scope |
| --- | --- |
| Storefront | Home page, product browsing, category navigation, product details, cart, checkout, and order tracking |
| Orders | Customer/order information, order status, payment status, courier, and tracking details |
| Admin panel | Product and category management, order operations, and customer/order views |
| Super Admin panel | Staff administration, site settings, operational oversight, and activity records |
| Authentication | Email one-time-code sign-in for staff panels |
| Payments | Cash on Delivery, SSLCommerz integration foundation, and manual bKash/Nagad payment workflows |

The database currently defines `SUPER_ADMIN` and `ADMIN` staff roles. Fine-grained permissions—such as allowing the Super Admin to grant or revoke product-management access for individual Admin users—must be implemented and verified before being treated as available.

## Technology stack

- **Web framework:** Next.js 15
- **UI:** React 19
- **Language:** TypeScript
- **Database:** PostgreSQL
- **ORM:** Prisma 6
- **Database hosting target:** Neon
- **Application hosting target:** Render
- **Email provider:** Resend
- **Payment gateway integration:** SSLCommerz
- **Validation:** Zod
- **Session/authentication utilities:** jose

## Repository structure

```text
.
├── app/                 # Next.js routes, pages, and API endpoints
├── components/          # Shared UI components
├── lib/                 # Shared utilities and application services
├── prisma/
│   ├── schema.prisma    # PostgreSQL data model
│   └── seed.ts          # Initial/demo data and staff bootstrap
├── public/              # Static assets
├── .env.example         # Environment variable template
├── package.json
└── render.yaml          # Render Blueprint configuration
```

> The exact contents may evolve as the application is developed.

## Requirements

- Node.js **20.9 or later**
- npm
- A PostgreSQL database (Neon is the intended hosted option)

## Run locally

1. Clone the repository and enter the project directory:

   ```bash
   git clone https://github.com/Rashed24170937/XEVRONA.git
   cd XEVRONA
   ```

2. Install dependencies:

   ```bash
   npm install
   ```

3. Create your local environment file:

   ```bash
   cp .env.example .env
   ```

4. Configure the required environment variables (see below), then generate the Prisma client and sync the schema:

   ```bash
   npx prisma generate
   npx prisma db push
   ```

5. If you intentionally want the seed data, run:

   ```bash
   npm run db:seed
   ```

6. Start the development server:

   ```bash
   npm run dev
   ```

Open http://localhost:3000.

## Environment configuration

Use `.env.example` as the source of truth for the variables required by the current code. Common deployment settings include:

| Variable | Purpose |
| --- | --- |
| `DATABASE_URL` | PostgreSQL pooled connection string |
| `DIRECT_URL` | Direct PostgreSQL connection string for Prisma operations |
| `AUTH_SECRET` | Strong, private secret for signing/verifying sessions |
| `NEXT_PUBLIC_SITE_URL` | Public website URL |
| `RESEND_API_KEY` | Resend API key for email delivery |
| `MAIL_FROM` | Verified sender identity |
| `SUPER_ADMIN_EMAIL` | Initial Super Admin email used by the seed/bootstrap flow |
| `SUPER_ADMIN_NAME` | Initial Super Admin display name |
| `ORDER_NOTIFY_EMAIL` | Destination for order notifications |
| `SSLCZ_STORE_ID` | SSLCommerz store ID |
| `SSLCZ_STORE_PASSWORD` | SSLCommerz store password |
| `SSLCZ_LIVE` | Whether SSLCommerz live mode is enabled |
| `SEED_DEMO` | Controls demo seed data where supported by the deployment configuration |

Never commit real credentials, database URLs, API keys, or `.env` files to Git.

## Database

The Prisma schema currently models:

- Staff accounts and email OTP records
- Product categories and products
- Orders and order items
- Payment methods and payment statuses
- Site settings and administrative audit logs

Product prices and order totals are stored as integer amounts. For the current Bangladesh-focused checkout, treat these amounts as **BDT (৳)**. Any future international pricing or currency conversion must be added explicitly; it should not silently change the canonical product price.

For production, use a managed PostgreSQL database, keep credentials private, and configure an appropriate backup/restore policy.

## Deployment overview

The repository includes a `render.yaml` Blueprint for a Render web service. The intended production topology is:

1. **GitHub** — source repository and deployment source.
2. **Neon** — managed PostgreSQL database.
3. **Render** — Next.js application hosting.
4. **Resend** — transactional email delivery.
5. **SSLCommerz** — online payment processing after merchant approval and credential configuration.

Before deploying:

- Review every environment variable in `render.yaml` and `.env.example`.
- Set the correct Neon pooled and direct connection strings.
- Configure a strong `AUTH_SECRET`.
- Set the real Super Admin email and name.
- Verify the Resend sending domain and sender address.
- Keep demo seeding disabled for production (`SEED_DEMO=false`) and inspect the build command before running database seed operations.
- Test the complete checkout and order lifecycle in a non-production environment first.
- Configure the production domain and HTTPS in Render.

Do not enable SSLCommerz live mode until the merchant account is approved, live credentials are installed securely, and payment callbacks/verification have been tested.

## Security and operational checklist

- [ ] Keep all secrets out of source control.
- [ ] Use HTTPS in production.
- [ ] Verify authorization on every protected server action and API route.
- [ ] Use least-privilege access for staff accounts.
- [ ] Test OTP expiry, attempt limits, and rate limiting.
- [ ] Validate prices, stock, order totals, and payment status on the server.
- [ ] Verify payment notifications with the payment provider before marking orders paid.
- [ ] Disable demo data in production.
- [ ] Configure database backups and test recovery.
- [ ] Review privacy, returns, shipping, and terms policies before accepting real orders.

## Roadmap

The following are areas for future implementation or verification—not promises that they are already production-ready:

- Granular, Super Admin-controlled permissions for Admin accounts
- Complete English/Bengali interface coverage
- International shipping, localized checkout, and multi-currency display/conversion
- Product image upload and managed media storage
- Courier service API integrations
- Customer accounts, product reviews, and discount/coupon workflows
- Automated unit, integration, and end-to-end test coverage
- Production monitoring, alerting, and operational reporting

## Available scripts

| Command | Description |
| --- | --- |
| `npm run dev` | Start the local development server |
| `npm run build` | Create a production build |
| `npm start` | Start the production server |
| `npm run db:push` | Synchronize the Prisma schema with the database |
| `npm run db:seed` | Run the Prisma seed script |

## Contributing and project changes

Make changes on the repository's existing `main` branch unless the project owner explicitly requests otherwise. Review the impact of database/schema changes before deployment, and never commit secrets or production data.

## License

**Proprietary — All Rights Reserved.**

The XEVRONA source code and associated project materials are proprietary. No permission is granted to copy, modify, distribute, publish, sublicense, or use this software or its materials without prior written permission from the rights holder, except where applicable law expressly permits otherwise.

See the [`LICENSE`](./LICENSE) file for the full notice. This notice does not replace any separate written agreement or applicable legal requirements.
