# RIMS Cloud Functions

## Purpose

`createProductionCrew` implements SRS FR-01 using the Firebase Admin SDK.
The Flutter client invokes this callable function; it never creates a second
Firebase Authentication user on the manager's device.

## Prerequisites

1. Firebase project `rims-project-d246b` must have billing enabled where
   required by the selected Cloud Functions plan.
2. Install Node.js 20 and the Firebase CLI.
3. Enable Email/Password in Firebase Authentication.
4. Create the first Management user through a trusted administrative process.
5. Create `users/{managementUid}` in Firestore with:
   - `uid`: the Firebase Auth UID
   - `name`: manager name
   - `email`: manager email
   - `role`: `management`
   - `isActive`: `true`

Never allow a client app to create or change its own `role` field.

## Deploy

From the repository root:

```bash
cd functions
npm install
cd ..
firebase deploy --only functions:createProductionCrew
```

Deploy Firestore rules separately after reviewing any rules required by the
inventory, expense, and quality-control modules:

```bash
firebase deploy --only firestore:rules
```

## Important

- The function uses the `asia-southeast1` region; the Flutter repository calls
  the same region.
- The caller must be signed in and have an active Management profile.
- The function always assigns `production_crew`; no client-supplied role is
  accepted.
- A temporary password is sent over the authenticated callable HTTPS channel.
  Deliver it to the crew member securely and require a password-change flow
  before production use.
- Enable Firebase App Check before production deployment and set
  `enforceAppCheck: true` after all supported clients are configured.
- The Firestore rules intentionally deny client writes to user profiles.
  Additional rules for inventory, expense, and batch collections must be added
  by their respective module owners.
