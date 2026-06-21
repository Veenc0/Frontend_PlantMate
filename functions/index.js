const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.database();

// =============================================================================
// 1. OFFLINE DETECTION
// Runs every minute. Marks any device that hasn't reported in 3 minutes as offline.
// =============================================================================
exports.markOfflineDevices = functions.pubsub
  .schedule('every 1 minutes')
  .onRun(async () => {
    const snapshot = await db.ref('devices').once('value');
    if (!snapshot.exists()) return;

    const now = Date.now();
    const threshold = 3 * 60 * 1000; // 3 minutes
    const updates = {};

    snapshot.forEach(child => {
      const device = child.val();
      const lastSeen = device.lastSeen || 0;
      const isStale = (now - lastSeen) > threshold;

      if (isStale && device.status !== 'offline') {
        updates[`${child.key}/status`] = 'offline';
      }
    });

    if (Object.keys(updates).length > 0) {
      await db.ref('devices').update(updates);
      console.log('Marked offline:', Object.keys(updates));
    }
  });

// =============================================================================
// 2. MOISTURE NOTIFICATIONS
// Triggers when sensor data updates. Sends FCM push notification if a plant
// is critically dry. Throttled to once per 4 hours per sensor.
// =============================================================================
exports.checkMoistureAndNotify = functions.database
  .ref('devices/{deviceId}/sensors/{sensorId}')
  .onWrite(async (change, context) => {
    const sensor = change.after.val();
    if (!sensor || !sensor.moisture) return;

    const { deviceId, sensorId } = context.params;
    const moisture = sensor.moisture;
    const plantInfo = sensor.plantInfo;
    const minThreshold = plantInfo?.minMoistureThreshold ?? 30;
    const plantName = plantInfo?.commonName ?? `Port ${parseInt(sensorId.replace('s', '')) + 1}`;

    // Only notify when critically dry (at or below threshold)
    if (moisture > minThreshold) return;

    // Throttle: max one notification per sensor every 4 hours
    const throttlePath = `notifications/lastSent/${deviceId}/${sensorId}`;
    const lastSentSnap = await db.ref(throttlePath).once('value');
    const lastSent = lastSentSnap.val() || 0;
    const fourHours = 4 * 60 * 60 * 1000;

    if (Date.now() - lastSent < fourHours) return;

    // Get all registered FCM tokens
    const tokensSnap = await db.ref('fcmTokens').once('value');
    if (!tokensSnap.exists()) return;

    const tokens = Object.keys(tokensSnap.val());
    if (tokens.length === 0) return;

    // Build the notification
    const isCritical = moisture <= (minThreshold - 5);
    const title = isCritical ? `🚨 ${plantName} needs water now!` : `💧 ${plantName} is getting dry`;
    const body = `Moisture is at ${moisture}% — ${isCritical ? 'water immediately' : 'water soon'}.`;

    const message = {
      notification: { title, body },
      data: { deviceId, sensorId },
      tokens,
    };

    try {
      const response = await admin.messaging().sendEachForMulticast(message);
      console.log(`Sent to ${response.successCount}/${tokens.length} tokens for ${deviceId}/${sensorId}`);

      // Remove any invalid tokens
      const invalidTokens = [];
      response.responses.forEach((res, i) => {
        if (!res.success && res.error?.code === 'messaging/registration-token-not-registered') {
          invalidTokens.push(tokens[i]);
        }
      });
      for (const token of invalidTokens) {
        await db.ref(`fcmTokens/${token}`).remove();
      }

      // Update throttle timestamp
      await db.ref(throttlePath).set(Date.now());
    } catch (e) {
      console.error('FCM error:', e);
    }
  });
