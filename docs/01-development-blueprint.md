# TriCora Development Blueprint

## Product
TriCora is a digital tricycle transportation management system for Bongao, Tawi-Tawi.

## Platforms
- Android application
- Web application

One Flutter codebase will be used. Layouts will adapt to phone and desktop/browser widths.

## Roles
1. Passenger
2. Driver
3. Terminal operator (administrative role)

Role assignment must be stored in trusted backend data. A user must not be able to grant themselves the terminal role through client-side form input.

## Main feature areas
- Authentication and account recovery
- Passenger dashboard and nearby drivers
- Driver profile and verification
- Driver availability
- Immediate ride requests
- Advance reservations
- Trip lifecycle
- Fare rates and fare reports
- Terminal operations dashboard
- Notifications and audit history

## Suggested implementation order
1. Project/toolchain setup and visual theme
2. Firebase project and app registration
3. Authentication and role-based routing
4. Firestore data models and security rules
5. Passenger screens
6. Driver screens
7. Terminal screens
8. Ride request and reservation workflows
9. Google Maps and location
10. Notifications
11. Automated tests and security review
12. Android and Web deployment

## Important product decisions still to confirm
- Whether phone-number authentication, email/password, or both will be supported.
- Exact driver verification documents and who may approve them.
- Whether passenger chooses a specific driver or sends a request to nearby eligible drivers.
- Fare-rate source and route/distance calculation rules.
- Cancellation rules, expiry times, and no-show handling.
- Whether terminal operators can see live locations, and under what circumstances.
- Whether driver phone number is shown to passengers only after a ride is accepted.

## Non-functional requirements
- Least-privilege access
- Data minimization and privacy
- Clear request status and error messages
- Reliable handling of duplicate requests
- Responsive Android/Web layouts
- Audit trail for approvals and fare reports
- Backup and recovery plan
