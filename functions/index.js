const admin = require("firebase-admin");
const {onDocumentWritten} = require("firebase-functions/v2/firestore");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const logger = require("firebase-functions/logger");

admin.initializeApp();

const db = admin.firestore();

function startOfDay(date) {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate());
}

function monthKeyFor(date) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}`;
}

function challengeMetricValue(entry, type) {
  switch (type) {
    case "longestStreak":
      return entry.bestStreakWithinMonth || 0;
    case "mostCheckIns":
    case "hitTargetCheckIns":
    default:
      return entry.checkInCount || 0;
  }
}

async function getActiveChallenge(gymId, monthKey) {
  const snap = await db
      .collection("gyms")
      .doc(gymId)
      .collection("challenges")
      .where("monthKey", "==", monthKey)
      .where("status", "==", "active")
      .limit(1)
      .get();

  if (snap.empty) return null;
  return {
    id: snap.docs[0].id,
    ...snap.docs[0].data(),
  };
}

async function recomputeLeaderboard(gymId, monthKey) {
  const monthStart = new Date(`${monthKey}-01T00:00:00.000Z`);
  const nextMonth = new Date(Date.UTC(monthStart.getUTCFullYear(), monthStart.getUTCMonth() + 1, 1));

  const [attendanceSnap, membersSnap, activeChallenge] = await Promise.all([
    db.collection("attendance")
        .where("gymId", "==", gymId)
        .where("date", ">=", admin.firestore.Timestamp.fromDate(monthStart))
        .where("date", "<", admin.firestore.Timestamp.fromDate(nextMonth))
        .get(),
    db.collection("members")
        .where("gymId", "==", gymId)
        .get(),
    getActiveChallenge(gymId, monthKey),
  ]);

  const membersById = new Map();
  membersSnap.docs.forEach((doc) => {
    membersById.set(doc.id, doc.data());
  });

  const attendanceByMember = new Map();
  attendanceSnap.docs.forEach((doc) => {
    const row = doc.data();
    if (row.present === false) return;
    const memberId = row.memberId;
    const member = membersById.get(memberId);
    if (!member || member.status === "pending") return;
    const list = attendanceByMember.get(memberId) || [];
    list.push(row);
    attendanceByMember.set(memberId, list);
  });

  const entries = [];

  for (const [memberId, rows] of attendanceByMember.entries()) {
    const member = membersById.get(memberId);
    const uniqueDays = rows
        .map((row) => {
          const date = row.date.toDate();
          return new Date(date.getFullYear(), date.getMonth(), date.getDate());
        })
        .sort((a, b) => a - b);

    let bestStreak = 0;
    let current = 0;
    let previous = null;
    uniqueDays.forEach((day) => {
      if (previous && (day - previous) / 86400000 === 1) {
        current += 1;
      } else {
        current = 1;
      }
      if (current > bestStreak) bestStreak = current;
      previous = day;
    });

    let currentStreak = 0;
    previous = null;
    for (const day of uniqueDays) {
      if (previous && (day - previous) / 86400000 === 1) {
        currentStreak += 1;
      } else {
        currentStreak = 1;
      }
      previous = day;
    }

    const lastCheckInAt = rows
        .map((row) => (row.checkInAt || row.markedAt).toDate())
        .sort((a, b) => a - b)
        .at(-1) || null;

    const entry = {
      memberId,
      memberName: member.name || "Member",
      gymId,
      monthKey,
      checkInCount: uniqueDays.length,
      currentStreakWithinMonth: currentStreak,
      bestStreakWithinMonth: bestStreak,
      lastCheckInAt,
      challengeProgress: {},
    };

    if (activeChallenge) {
      const currentValue = challengeMetricValue(entry, activeChallenge.type);
      entry.challengeProgress[activeChallenge.id] = {
        currentValue,
        targetValue: activeChallenge.targetValue || 0,
        completed: currentValue >= (activeChallenge.targetValue || 0),
      };
    }

    entries.push(entry);
  }

  entries.sort((a, b) => {
    if (b.checkInCount !== a.checkInCount) return b.checkInCount - a.checkInCount;
    if (b.bestStreakWithinMonth !== a.bestStreakWithinMonth) {
      return b.bestStreakWithinMonth - a.bestStreakWithinMonth;
    }
    const aTime = a.lastCheckInAt ? a.lastCheckInAt.getTime() : Number.MAX_SAFE_INTEGER;
    const bTime = b.lastCheckInAt ? b.lastCheckInAt.getTime() : Number.MAX_SAFE_INTEGER;
    return aTime - bTime;
  });

  const batch = db.batch();
  entries.forEach((entry, index) => {
    const ref = db
        .collection("gyms")
        .doc(gymId)
        .collection("leaderboard_entries")
        .doc(entry.memberId);
    batch.set(ref, {
      ...entry,
      rank: index + 1,
      lastCheckInAt: entry.lastCheckInAt ? admin.firestore.Timestamp.fromDate(entry.lastCheckInAt) : null,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
  });

  await batch.commit();
}

exports.onAttendanceWrite = onDocumentWritten(
    {
      document: "attendance/{attendanceId}",
      region: "us-central1",
    },
    async (event) => {
      const data = event.data.after.exists ? event.data.after.data() : event.data.before.data();
      if (!data || !data.gymId) return;
      const date = data.date?.toDate ? data.date.toDate() : new Date();
      const monthKey = data.monthKey || monthKeyFor(date);
      await recomputeLeaderboard(data.gymId, monthKey);
    },
);

exports.onChallengeWrite = onDocumentWritten(
    {
      document: "gyms/{gymId}/challenges/{challengeId}",
      region: "us-central1",
    },
    async (event) => {
      const data = event.data.after.exists ? event.data.after.data() : event.data.before.data();
      if (!data || !data.monthKey) return;
      await recomputeLeaderboard(event.params.gymId, data.monthKey);
    },
);

async function sendWhatsappTemplate({to, templateName, bodyVariables}) {
  const token = process.env.WHATSAPP_TOKEN;
  const phoneNumberId = process.env.WHATSAPP_PHONE_NUMBER_ID;
  if (!token || !phoneNumberId) {
    throw new Error("Missing WhatsApp credentials");
  }

  const response = await fetch(
      `https://graph.facebook.com/v19.0/${phoneNumberId}/messages`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${token}`,
        },
        body: JSON.stringify({
          messaging_product: "whatsapp",
          to,
          type: "template",
          template: {
            name: templateName,
            language: {code: "en"},
            components: [
              {
                type: "body",
                parameters: bodyVariables.map((value) => ({
                  type: "text",
                  text: value,
                })),
              },
            ],
          },
        }),
      },
  );

  const payload = await response.json();
  if (!response.ok) {
    throw new Error(payload.error?.message || "WhatsApp send failed");
  }
  return payload.messages?.[0]?.id || "";
}

exports.sendRenewalReminders = onSchedule(
    {
      schedule: "0 9 * * *",
      timeZone: "Asia/Kolkata",
      region: "us-central1",
    },
    async () => {
      const gymsSnap = await db.collection("gyms").get();

      for (const gymDoc of gymsSnap.docs) {
        const gym = gymDoc.data();
        const settings = gym.communicationSettings || {};
        if (!settings.automatedWhatsappRemindersEnabled) {
          continue;
        }

        const membersSnap = await db.collection("members")
            .where("gymId", "==", gymDoc.id)
            .get();

        for (const memberDoc of membersSnap.docs) {
          const member = memberDoc.data();
          if (member.status === "pending") continue;

          const expiryDate = member.expiryDate?.toDate ? member.expiryDate.toDate() : null;
          const startDate = member.startDate?.toDate ? member.startDate.toDate() : null;
          if (!expiryDate || !startDate) continue;

          const normalizedPhone = member.normalizedPhone || "";
          if (!normalizedPhone || member.whatsappOptIn === false) {
            continue;
          }

          const diffDays = Math.floor((startOfDay(expiryDate) - startOfDay(new Date())) / 86400000);
          let reminderType = null;
          if (diffDays === 3) reminderType = "dueSoon3d";
          if (diffDays === 0) reminderType = "dueToday";
          if (diffDays === -3) reminderType = "overdue3d";
          if (!reminderType) continue;

          const cycleKey = `${memberDoc.id}_${reminderType}_${startOfDay(expiryDate).toISOString().slice(0, 10)}`;
          const logRef = db
              .collection("gyms")
              .doc(gymDoc.id)
              .collection("reminder_logs")
              .doc(cycleKey);

          const existingLog = await logRef.get();
          if (existingLog.exists) continue;

          const templateName = process.env.WHATSAPP_TEMPLATE_NAME || "gymflow_renewal_reminder";
          const bodyVariables = [
            member.name || "Member",
            gym.name || "GymFlow",
            startOfDay(expiryDate).toLocaleDateString("en-IN"),
            settings.renewalInstructions || "Renew at the front desk.",
          ];

          try {
            await logRef.set({
              gymId: gymDoc.id,
              memberId: memberDoc.id,
              cycleStartDate: admin.firestore.Timestamp.fromDate(startDate),
              cycleExpiryDate: admin.firestore.Timestamp.fromDate(expiryDate),
              reminderType,
              channel: "whatsapp",
              status: "queued",
              providerMessageId: "",
              failureReason: "",
              createdAt: admin.firestore.FieldValue.serverTimestamp(),
              sentAt: null,
            }, {merge: true});

            const providerMessageId = await sendWhatsappTemplate({
              to: normalizedPhone,
              templateName,
              bodyVariables,
            });

            await logRef.set({
              status: "sent",
              providerMessageId,
              sentAt: admin.firestore.FieldValue.serverTimestamp(),
            }, {merge: true});
          } catch (error) {
            logger.error("Renewal reminder failed", {
              gymId: gymDoc.id,
              memberId: memberDoc.id,
              error: String(error),
            });
            await logRef.set({
              gymId: gymDoc.id,
              memberId: memberDoc.id,
              cycleStartDate: admin.firestore.Timestamp.fromDate(startDate),
              cycleExpiryDate: admin.firestore.Timestamp.fromDate(expiryDate),
              reminderType,
              channel: "whatsapp",
              status: "failed",
              providerMessageId: "",
              failureReason: String(error),
              createdAt: admin.firestore.FieldValue.serverTimestamp(),
              sentAt: null,
            }, {merge: true});
          }
        }
      }
    },
);
