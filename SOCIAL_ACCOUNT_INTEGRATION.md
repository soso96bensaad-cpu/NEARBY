# NEARBY social account linking

## Goal

Connect Instagram, Facebook, and TikTok from the NEARBY profile using each provider's official authorization flow. Never ask users for provider passwords. Each provider connection is optional. Public handles are shown only after the NEARBY user explicitly accepts the visibility notice. Users must be able to disconnect each provider and withdraw display consent.

## Repository baseline reviewed

- Flutter profile UI currently contains display name, bio, and profile photo only.
- No social OAuth client, callback handler, or backend is present in this branch.
- Firestore `users/{uid}` is owner-only and has a strict field allow-list.
- Firestore `publicProfiles/{uid}` reads are deliberately denied; do not open collection-wide reads to implement social display.
- The current public profile schema has no social-handle fields.

## Required architecture

1. Flutter requests an OAuth start URL from a trusted backend while the user is signed in to NEARBY.
2. Backend validates the Firebase ID token, creates a one-time state value bound to the NEARBY UID and provider, and redirects to the provider's official authorization page.
3. Provider redirects to the backend callback. Backend validates state, exchanges the authorization code server-side, fetches only permitted profile fields, and stores provider tokens server-side.
4. Backend returns a minimal connection result to the app. Provider access tokens and client secrets must never be written to Firestore documents readable by the app or shipped in Flutter assets.
5. The app stores only minimal connection metadata and the approved public handle. Publication requires a separate, explicit NEARBY visibility consent.
6. Disconnect revokes the provider token when supported, deletes server-side credentials, and removes the public handle.
7. Withdrawal of NEARBY visibility consent immediately removes all social handles from public profile data without necessarily disconnecting the provider accounts.

## Provider eligibility must be checked before enabling each button

- **TikTok:** use Login Kit / OAuth and request only scopes approved for the app. The current developer setup has the `user.info.basic` scope selected. Confirm whether the approved response fields include the exact username/handle required; do not assume display name is a username. Never put the TikTok client secret in Flutter or Git.
- **Instagram:** Instagram's supported API/login products and permissions depend on account type and the selected Meta product. Do not promise personal-account username access until the exact current Meta product, account eligibility, permissions, and review status are confirmed. Do not use the retired Instagram Basic Display API.
- **Facebook:** use Meta Login and request only the minimum approved permissions. Do not assume a Facebook profile URL or username is available for every user; verify the current Graph API fields and app review requirements.

If a provider does not permit the requested field for a given account type, show that provider as unavailable for that account rather than silently substituting a manually typed link.

## Backend deployment gate

The repository does not currently contain a deployed OAuth backend. A backend host and its secrets must be configured before any OAuth button can work. Keep provider secrets in the backend host's encrypted secret store. Do not commit secrets, token values, or local environment files.

Required backend configuration (names are placeholders until the backend host is selected):

- `FIREBASE_PROJECT_ID=nearby-8b798`
- `TIKTOK_CLIENT_KEY`
- `TIKTOK_CLIENT_SECRET` (set directly in the backend secret manager)
- `META_APP_ID`
- `META_APP_SECRET` (set directly in the backend secret manager)
- Exact callback URLs registered in each provider developer console.

## Firestore security requirements

- Keep `users/{uid}` private and owner-only.
- Keep provider tokens out of Firestore client-readable documents; preferably store them only in backend-managed secret storage/database.
- Keep public-profile reads closed until a trusted, location-bounded discovery API is implemented and reviewed.
- If social handles are added to public profile documents later, allow only the approved provider handle fields and require the same atomic consent check as the existing public profile fields.
- Enforce disconnect and consent withdrawal server-side; client UI alone is not a security boundary.

## Acceptance tests before release

- Each provider can be connected and disconnected independently.
- OAuth state mismatch, expired state, replay, and cross-user callback attempts fail.
- No provider password is ever requested by NEARBY.
- No client bundle, repository file, Firestore client-readable document, or log contains provider secrets or access tokens.
- Only the exact approved handle fields are stored.
- No social handle is public before explicit consent.
- Withdrawing consent removes all handles from public output.
- Disconnect removes the handle and deletes/revokes stored credentials.
- Unsupported account types and unapproved scopes produce a clear, non-misleading message.
- Existing email-link and guest flows continue to work.

## Current status

Planning and repository inspection only. No provider authorization, backend deployment, secret configuration, Firestore rule changes, or production release has been performed yet.