# NEARBY email-code authentication setup

The app uses a six-digit email verification code. Firebase Authentication does not send numeric email OTPs by itself, so the code is generated and verified by trusted Firebase Cloud Functions. The code is never stored in a client-readable collection.

## Requirements before deployment

1. The Firebase project `nearby-8b798` must use the Blaze (pay-as-you-go) plan to deploy Cloud Functions. Google billing must be linked. Function usage may have free allowances, but usage beyond included quotas can be charged.
2. Configure an SMTP email provider (for example Brevo or Resend SMTP) and verify the sender address/domain with that provider.
3. Never commit SMTP credentials or the OTP hashing secret. Set them as Firebase Functions secrets.

## Install backend dependencies

From the project root:

```powershell
npm install --prefix functions
```

## Configure required secrets

Run each command from the project root. Firebase CLI prompts for the value; enter it privately and do not paste credentials into chat or GitHub.

```powershell
firebase functions:secrets:set SMTP_HOST --project nearby-8b798
firebase functions:secrets:set SMTP_PORT --project nearby-8b798
firebase functions:secrets:set SMTP_USER --project nearby-8b798
firebase functions:secrets:set SMTP_PASS --project nearby-8b798
firebase functions:secrets:set SMTP_FROM --project nearby-8b798
firebase functions:secrets:set OTP_HASH_SECRET --project nearby-8b798
```

Use port `587` for standard STARTTLS SMTP or `465` for implicit TLS. `SMTP_FROM` must be an approved sender, for example `NEARBY <no-reply@example.com>`. Generate a unique random value of at least 32 bytes for `OTP_HASH_SECRET`; do not reuse an email password.

## Deploy order

After the Blaze plan and all secrets are configured:

```powershell
firebase deploy --project nearby-8b798 --only functions
```

Test sending and verifying codes before deploying Firestore rules. The committed `firestore.rules` keeps private user records owner-only, only permits the limited public profile fields when consent is true, and denies all client reads of public profiles until the trusted location-bounded discovery service is implemented.

Only after reviewing and testing the rules, deploy them separately:

```powershell
firebase deploy --project nearby-8b798 --only firestore:rules
```

Do not deploy rules or functions before configuring the project billing and SMTP secrets. Do not place secrets in Dart code, `.env` files committed to Git, or the Flutter app.
