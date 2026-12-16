# Twilio Verify configuration

The customer linked-phone change and customer phone sign-in flows use Twilio Verify v2 with the SMS channel only. They do not use Voice, WhatsApp, or a second OTP database.

Configure these server-side environment variables on the API host before enabling the flow:

- `TWILIO_ACCOUNT_SID`
- `TWILIO_AUTH_TOKEN`
- `TWILIO_VERIFY_SERVICE_SID`
- `AUTH_SECRET` (at least 32 characters; use the same application signing secret)

Create a Verify Service in the Twilio Console and enable SMS. Keep all credentials private; never add them to Flutter, mobile/.env, source control, or client-visible configuration.

## Required SMS rate limit

The API attaches a privacy-preserving HMAC of the destination phone number to every SMS verification request using Twilio Verify Service Rate Limits. The stable Twilio Rate Limit unique name is `xevrona_phone_number`. This is shared by phone sign-in and linked-phone changes, so the same destination cannot bypass the limit by switching flows.

Before enabling live SMS:

1. In Twilio Console, open **Verify → Services → your service → Rate Limits** (or create the resource through the Verify Service Rate Limits API).
2. Create a Rate Limit with unique name exactly `xevrona_phone_number`.
3. Create a bucket for that Rate Limit with **Max = 10** and **Interval = 600 seconds**.
4. Keep SMS Fraud Guard enabled and review geographic permissions for the countries you intend to serve.
5. Confirm the service has the rate limit and bucket before testing.

If this rate-limit resource is missing or misnamed, Twilio rejects the verification request; the app does not silently fall back to unmetered SMS. Twilio also applies its built-in verification protections. See [Twilio Service Rate Limits](https://www.twilio.com/docs/verify/api/programmable-rate-limits) and [Verify Fraud Guard](https://www.twilio.com/docs/verify/preventing-toll-fraud/sms-fraud-guard).

The API expects phone numbers in E.164 format (for example, `+8801XXXXXXXXX`). For phone sign-in, the number must match exactly one existing customer account; ambiguous duplicate legacy numbers are rejected. If that account has email two-factor authentication enabled, the user must also complete the email verification step. For linked-phone changes, the current number remains unchanged until Twilio returns an approved verification check. The API then updates the existing Customer row and writes a customer account log.

A Twilio trial account can send verification messages only to recipient phone numbers verified in the Twilio Console. Upgrade and complete any required compliance profile before testing with arbitrary customers.

The feature branch intentionally does not change Render production environment variables, deploy the API, or alter the production database. Live SMS testing must wait until the credentials and Verify Service rate limit are configured in a separately approved deployment.

The app returns a generic request acknowledgement for phone sign-in so it does not reveal whether a number is registered.
