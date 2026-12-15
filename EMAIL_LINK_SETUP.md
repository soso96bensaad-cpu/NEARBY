# NEARBY passwordless email-link sign-in

NEARBY uses Firebase Authentication email-link sign-in (passwordless). Firebase sends the sign-in email directly; no Cloud Functions, SMTP credentials, OTP secrets, or Blaze billing plan are required.

## Firebase Console setup

1. Open Authentication > Sign-in method.
2. Enable Email/Password, then enable the Email link (passwordless sign-in) option.
3. Keep Anonymous enabled for guest access.
4. In Authentication > Settings > Authorized domains, make sure both `nearby-8b798.firebaseapp.com` and `nearby-8b798.web.app` are listed. The `web.app` domain is the app's email-link return destination.

## Web hosting

The email link returns to `https://nearby-8b798.web.app/finishSignIn`. Send and open email links from this same deployed web app origin so the saved email and sign-up consent remain available in that browser. Testing by sending from `localhost` and opening on `web.app` uses different browser storage and cannot restore the saved email. Build and deploy the Flutter web app to Firebase Hosting (Spark includes a free Hosting quota):

```powershell
flutter pub get
flutter build web
firebase deploy --project nearby-8b798 --only hosting
```

Do not upgrade to Blaze for this authentication flow. Standard Hosting and Firebase Authentication quotas still apply; review Firebase's current free-tier limits.

## Android and iOS

Android intent-filter and iOS Associated Domains entitlement are configured for `nearby-8b798.firebaseapp.com`. Confirm the Android and iOS app IDs in Firebase match `com.example.nearby`. For iOS App Links on a real device, the Apple Developer signing configuration must include the Associated Domains capability.

## Account behavior

- Users enter an email and receive a secure sign-in link.
- New email addresses create an account; existing email addresses sign in.
- When a guest chooses account creation, NEARBY links the email credential to the current anonymous Firebase user to preserve the UID and Firestore profile.
- If that email already belongs to another account, the user can choose to sign in to that existing account; guest data is not transferred.
- Visibility consent remains optional and unchecked by default.
