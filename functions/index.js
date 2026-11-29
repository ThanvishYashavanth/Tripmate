
const {setGlobalOptions} = require("firebase-functions");
const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {initializeApp} = require("firebase-admin/app");
const {
  FieldValue,
  getFirestore,
} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");

initializeApp();

const db = getFirestore();
const messaging = getMessaging();

setGlobalOptions({
  maxInstances: 5,
  region: "asia-south1",
});

/**
 * Verifies that the caller is an authenticated administrator.
 * @param {Object} request - The callable function request.
 * @return {Promise<void>} Resolves when the caller is an administrator.
 */
async function verifyAdmin(request) {
  if (!request.auth) {
    throw new HttpsError(
        "unauthenticated",
        "Please sign in before performing this action.",
    );
  }

  const adminSnapshot = await db
      .collection("users")
      .doc(request.auth.uid)
      .get();

  if (!adminSnapshot.exists ||
      adminSnapshot.data().role !== "admin") {
    throw new HttpsError(
        "permission-denied",
        "Only administrators can review vendor applications.",
    );
  }
}

/**
 * Saves an inbox notification and sends push notifications
 * to the user's enabled Firebase installations.
 *
 * Notification failures do not undo a completed vendor decision.
 *
 * @param {string} userId - The notification recipient.
 * @param {string} title - Notification title.
 * @param {string} message - Notification message.
 * @param {string} type - Notification type.
 * @param {string} applicationId - Vendor application ID.
 * @return {Promise<void>}
 */
async function sendVendorDecisionNotification(
    userId,
    title,
    message,
    type,
    applicationId,
) {
  const notificationRef = db
      .collection("users")
      .doc(userId)
      .collection("notifications")
      .doc();

  // Save the notification in the user's in-app notification inbox.
  try {
    await notificationRef.set({
      title,
      message,
      type,
      isRead: false,
      createdAt: FieldValue.serverTimestamp(),
      relatedTripId: "",
    });
  } catch (error) {
    console.error(
        "Could not save vendor notification:",
        error,
    );
  }

  // Find all enabled devices registered for this user.
  let installationsSnapshot;

  try {
    installationsSnapshot = await db
        .collection("users")
        .doc(userId)
        .collection("fcmInstallations")
        .where("enabled", "==", true)
        .get();
  } catch (error) {
    console.error(
        "Could not retrieve FCM installations:",
        error,
    );
    return;
  }

  if (installationsSnapshot.empty) {
    console.log(
        `No enabled FCM installations found for user ${userId}.`,
    );
    return;
  }

  // Send a push notification to each registered installation ID.
  const sendResults = await Promise.allSettled(
      installationsSnapshot.docs.map(async (installationDoc) => {
        const installationId = installationDoc.id;

        await messaging.send({
          fid: installationId,
          notification: {
            title,
            body: message,
          },
          data: {
            type,
            notificationId: notificationRef.id,
            applicationId,
          },
        });
      }),
  );

  sendResults.forEach((result, index) => {
    if (result.status === "rejected") {
      console.error(
          `Push notification failed for installation ${
            installationsSnapshot.docs[index].id
          }:`,
          result.reason,
      );
    }
  });
}

// Approve a pending vendor application.
exports.approveVendorApplication = onCall(async (request) => {
  await verifyAdmin(request);

  const applicationId = request.data.applicationId;

  if (typeof applicationId !== "string" ||
      applicationId.trim().length === 0) {
    throw new HttpsError(
        "invalid-argument",
        "A valid application ID is required.",
    );
  }

  const applicationRef = db
      .collection("vendorApplications")
      .doc(applicationId);

  const ownerUid = await db.runTransaction(async (transaction) => {
    const applicationSnapshot = await transaction.get(applicationRef);

    if (!applicationSnapshot.exists) {
      throw new HttpsError(
          "not-found",
          "Vendor application was not found.",
      );
    }

    const application = applicationSnapshot.data();

    if (application.status !== "pending") {
      throw new HttpsError(
          "failed-precondition",
          "This application has already been reviewed.",
      );
    }

    const applicationOwnerUid = application.ownerUid;

    if (typeof applicationOwnerUid !== "string" ||
        applicationOwnerUid.length === 0 ||
        applicationOwnerUid !== applicationId) {
      throw new HttpsError(
          "failed-precondition",
          "The application owner information is invalid.",
      );
    }

    const userRef = db.collection("users").doc(applicationOwnerUid);
    const userSnapshot = await transaction.get(userRef);

    if (!userSnapshot.exists) {
      throw new HttpsError(
          "not-found",
          "The vendor's user profile was not found.",
      );
    }

    const userData = userSnapshot.data();

    if (userData.role !== "customer" &&
        userData.role !== "vendor") {
      throw new HttpsError(
          "failed-precondition",
          "The user's current role cannot be changed to vendor.",
      );
    }

    transaction.update(userRef, {
      role: "vendor",
    });

    transaction.update(applicationRef, {
      status: "approved",
      reviewedBy: request.auth.uid,
      reviewedAt: new Date(),
    });

    return applicationOwnerUid;
  });

  // Send notification only after the approval transaction succeeds.
  await sendVendorDecisionNotification(
      ownerUid,
      "Vendor Application Approved",
      "Your vendor application has been approved. " +
      "You can now access your vendor dashboard.",
      "vendor_approved",
      applicationId,
  );

  return {
    success: true,
    message: "Vendor application approved.",
  };
});

// Reject a pending vendor application.
exports.rejectVendorApplication = onCall(async (request) => {
  await verifyAdmin(request);

  const applicationId = request.data.applicationId;

  if (typeof applicationId !== "string" ||
      applicationId.trim().length === 0) {
    throw new HttpsError(
        "invalid-argument",
        "A valid application ID is required.",
    );
  }

  const applicationRef = db
      .collection("vendorApplications")
      .doc(applicationId);

  const ownerUid = await db.runTransaction(async (transaction) => {
    const applicationSnapshot = await transaction.get(applicationRef);

    if (!applicationSnapshot.exists) {
      throw new HttpsError(
          "not-found",
          "Vendor application was not found.",
      );
    }

    const application = applicationSnapshot.data();

    if (application.status !== "pending") {
      throw new HttpsError(
          "failed-precondition",
          "This application has already been reviewed.",
      );
    }

    const applicationOwnerUid = application.ownerUid;

    if (typeof applicationOwnerUid !== "string" ||
        applicationOwnerUid.length === 0 ||
        applicationOwnerUid !== applicationId) {
      throw new HttpsError(
          "failed-precondition",
          "The application owner information is invalid.",
      );
    }

    transaction.update(applicationRef, {
      status: "rejected",
      reviewedBy: request.auth.uid,
      reviewedAt: new Date(),
    });

    return applicationOwnerUid;
  });

  // Send notification only after the rejection transaction succeeds.
  await sendVendorDecisionNotification(
      ownerUid,
      "Vendor Application Update",
      "Your vendor application was not approved. " +
      "Please review your application details.",
      "vendor_rejected",
      applicationId,
  );

  return {
    success: true,
    message: "Vendor application rejected.",
  };
});
