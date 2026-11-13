# Security and Privacy Plan

## Authentication
Use Firebase Authentication. The app's selected role is not proof of authorization.

## Authorization
- Passenger: read/update permitted own profile; create and read own requests/reservations; read only approved public driver fields.
- Driver: read assigned requests; update own availability; respond to eligible requests; update only permitted trip fields.
- Terminal operator: access only records within their authorized terminal scope.
- Platform-level administrative actions should be restricted to trusted server-side code or tightly controlled custom claims.

## Sensitive information
Keep driver's license number, full home address, identity documents, and private phone data out of public driver documents. Store verification records in a restricted collection or private Storage path.

## Location
- Request location permission only when the feature needs it.
- Explain when location is shared.
- Share driver location only while the driver has explicitly enabled availability/location sharing.
- Stop or reduce location updates when offline.
- Do not expose precise passenger location to unrelated drivers.
- Define retention periods for historical location data.

## Server-side validation
Use trusted Cloud Functions for:
- approving driver accounts
- accepting a request atomically
- changing trip state
- calculating or validating fares
- sending trusted notifications
- writing audit events

## Before production
- Write and test Firestore Security Rules.
- Test each role with separate test accounts.
- Enable App Check where supported.
- Configure backups and monitoring.
- Review privacy notice, consent, retention, and applicable legal obligations.
- Never use production personal data in development tests.
