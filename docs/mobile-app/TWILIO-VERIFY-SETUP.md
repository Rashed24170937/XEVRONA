# Phone-number verification: not enabled

XEVRONA's current customer phone-number policy is **no SMS/OTP verification**.

- Customers may add, change, or clear the phone number on their account.
- The phone number is saved as unverified.
- Customer sign-in uses email/password and email OTP; phone-number sign-in is not exposed in the mobile app.
- Do not configure or enable Twilio Verify for this flow. No paid SMS provider is required.

This file is retained as a migration note because older commits included a Twilio Verify implementation. Those older setup instructions do not describe the current product requirement and must not be followed.

The phone-number change endpoint and mobile UI must continue to avoid sending SMS, requesting an SMS code, or marking the phone number as verified. Any future change to this policy requires explicit product approval.
