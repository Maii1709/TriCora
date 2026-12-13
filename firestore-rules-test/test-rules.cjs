
const fs = require("node:fs");
const path = require("node:path");
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require("@firebase/rules-unit-testing");

const {
  doc,
  setDoc,
  GeoPoint,
  serverTimestamp,
} = require("firebase/firestore");

async function main() {
  const rulesPath = path.resolve(__dirname, "../firestore.rules");

  if (!fs.existsSync(rulesPath)) {
    throw new Error(
      `Cannot find firestore.rules at: ${rulesPath}`
    );
  }

  const testEnv = await initializeTestEnvironment({
    projectId: "tricora-2d188",
    firestore: {
      host: "127.0.0.1",
      port: 8080,
      rules: fs.readFileSync(rulesPath, "utf8"),
    },
  });

  try {
    const passengerId = "OkZUtjUBkKOBkhP2Bt8cGYSNx6D3";
    const driverId = "GuWoHxfdqvaKL8CP7IZx0fMt8Db2";

    console.log("\n1. Preparing test profiles...");

    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();

      await setDoc(doc(db, "users", passengerId), {
        uid: passengerId,
        fullName: "Mailyn Bani",
        mobileNumber: "09170000000",
        email: "passenger@test.com",
        role: "passenger",
        accountStatus: "active",
      });

      await setDoc(doc(db, "users", driverId), {
        uid: driverId,
        fullName: "Rhayan Lodovice",
        mobileNumber: "09170000001",
        email: "driver@test.com",
        role: "driver",
        accountStatus: "active",
        vehicleType: "TBA",
        vehiclePlate: "TBA",
        driverVerificationStatus: "approved",
        availabilityStatus: "available",
        isAvailable: true,
      });

      await setDoc(
        doc(db, "driver_public_profiles", driverId),
        {
          uid: driverId,
          fullName: "Rhayan Lodovice",
          vehicleType: "TBA",
          vehiclePlate: "TBA",
          verificationStatus: "approved",
          availabilityStatus: "available",
          updatedAt: new Date(),
        }
      );
    });

    console.log("Profiles prepared.");

    console.log("\n2. Testing passenger ride creation...");

    const passengerContext = testEnv.authenticatedContext(
      passengerId
    );

    const db = passengerContext.firestore();

    const rideRef = doc(db, "rides", "test-ride-001");

    const rideData = {
      rideId: "test-ride-001",
      passengerId: passengerId,
      passengerName: "Mailyn Bani",
      passengerMobile: "09170000000",
      driverId: driverId,
      driverName: "Rhayan Lodovice",
      vehicleType: "TBA",
      vehiclePlate: "TBA",
      pickupLocation: "Pickup Point",
      destination: "Destination Point",
      pickupCoordinates: new GeoPoint(14.59, 121.0),
      destinationCoordinates: new GeoPoint(
        14.590062297180749,
        121.0060725212097
      ),
      driverLocation: null,
      lastLocationUpdatedAt: null,
      status: "pending",
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    };

    try {
      await assertSucceeds(setDoc(rideRef, rideData));
      console.log("\nPASS: Ride creation was allowed.");
    } catch (error) {
      console.log("\nFAIL: Ride creation was rejected.");
      console.log("Error:", error.message);
    }

  } finally {
    await testEnv.cleanup();
  }
}

main().catch((error) => {
  console.error("\nTEST SCRIPT ERROR:", error);
  process.exitCode = 1;
});
