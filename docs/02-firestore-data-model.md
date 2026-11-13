# Proposed Firestore Data Model

This is a starting proposal. Validate it against the final workflows before production.

## `users/{uid}`
- `displayName`: string
- `email`: string, optional
- `phoneNumber`: string, optional
- `role`: `passenger | driver | terminal`
- `accountStatus`: `active | suspended | pending`
- `createdAt`: timestamp
- `updatedAt`: timestamp

## `drivers/{uid}`
- `verificationStatus`: `pending | approved | rejected | expired`
- `availability`: `available | on_trip | offline`
- `vehicleId`: string
- `terminalId`: string
- `ratingAverage`: number
- `completedTrips`: number
- `lastLocation`: GeoPoint (only while sharing location)
- `locationUpdatedAt`: timestamp

## `vehicles/{vehicleId}`
- `driverId`: string
- `bodyNumber`: string
- `makeModel`: string
- `color`: string
- `registrationStatus`: string
- `terminalId`: string

## `terminals/{terminalId}`
- `name`: string
- `address`: string
- `operatorUids`: array of authorized UIDs

## `ride_requests/{requestId}`
- `passengerId`: string
- `driverId`: string, nullable until assigned
- `pickup`: GeoPoint and display address
- `destination`: GeoPoint and display address
- `requestedAt`: timestamp
- `status`: `pending | accepted | rejected | cancelled | expired`
- `estimatedFare`: number, optional
- `fareCurrency`: `PHP`

## `reservations/{reservationId}`
- `passengerId`: string
- `driverId`: string, nullable until assigned
- `pickup`: GeoPoint and address
- `destination`: GeoPoint and address
- `scheduledAt`: timestamp
- `status`: `pending | accepted | rejected | cancelled | completed`

## `trips/{tripId}`
- `requestId`: string, optional
- `reservationId`: string, optional
- `passengerId`: string
- `driverId`: string
- `status`: `accepted | driver_arriving | in_progress | completed | cancelled`
- `startedAt`: timestamp, optional
- `completedAt`: timestamp, optional
- `finalFare`: number, optional

## `fare_rates/{rateId}`
- `originAreaId`: string
- `destinationAreaId`: string
- `minimumFare`: number
- `maximumFare`: number
- `currency`: `PHP`
- `effectiveFrom`: timestamp
- `effectiveUntil`: timestamp, optional
- `approvedBy`: string

## `fare_reports/{reportId}`
- `passengerId`: string
- `driverId`: string, optional
- `tripId`: string, optional
- `reportedFare`: number
- `details`: string
- `status`: `submitted | under_review | resolved | dismissed`
- `createdAt`: timestamp

## `notifications/{notificationId}`
- `recipientUid`: string
- `type`: string
- `title`: string
- `body`: string
- `relatedDocumentId`: string, optional
- `readAt`: timestamp, optional
- `createdAt`: timestamp

## Data integrity notes
- Use Firestore transactions or trusted Cloud Functions for accepting requests and preventing two drivers from claiming the same request.
- Do not trust fare totals, role claims, verification state, or trip completion submitted by an untrusted client.
- Avoid exposing license numbers, home addresses, and private contact details in public driver listings.
- Design indexes for actual query patterns before launch.
- Consider geohash-based querying or a dedicated geo-query approach for nearby-driver discovery.
