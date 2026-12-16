# Twilio Verify configuration

The customer linked-phone change flow uses Twilio Verify v2 with the SMS channel only. It does not use Voice, WhatsApp, or a second OTP database.

Configure these server-side environment variables on the API host before enabling the flow:

- `TWILIO_ACCOUNT_SID`
- `TWILIO_AUTH_TOKEN`
- `TWILIO_VERIFY_SERVICE_SID`

Create a Verify Service in the Twilio Console and enable SMS. Keep all three values private; never add them to Flutter, mobile/.env, source control, or client-visible configuration.

The API expects phone numbers in E.164 format (for example, `+8801XXXXXXXXX`). The current linked number remains unchanged until Twilio returns an approved verification check. The API then updates the existing Customer row and writes a customer account log.

A Twilio trial account can send verification messages only to recipient phone numbers verified in the Twilio Console. Upgrade and complete any required compliance profile before testing with arbitrary customers.

The feature branch intentionally does not change Render production environment variables, deploy the API, or alter the production database. Live SMS testing must wait until the credentials and Verify Service are configured in a separately approved deployment.
