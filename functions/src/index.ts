import { onDocumentCreated, onDocumentUpdated } from "firebase-functions/v2/firestore";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { setGlobalOptions } from "firebase-functions/v2";
import * as admin from "firebase-admin";

setGlobalOptions({ region: "southamerica-east1" });

admin.initializeApp();
const db = admin.firestore();
const fcm = admin.messaging();

const COLLECTIONS = {
  EVENTS: "events",
  GROUPS: "groups",
  USERS: "users",
};
const TIMEZONE = "America/Sao_Paulo";
const RECURRING_INTERVAL_DAYS = 7;
const DEFAULT_EVENT_DURATION_MINUTES = 120;

export const onEventCreated = onDocumentCreated(
  `${COLLECTIONS.EVENTS}/{eventId}`,
  async (event) => {
    const eventData = event.data?.data();
    if (!eventData) return;

    const { name: eventName, groupId, invitedUids = [] } = eventData;
    if (invitedUids.length === 0) return;

    const groupName = await getGroupName(groupId);
    const payload = buildPayload(
      `🗓️ Novo Evento em ${groupName}!`,
      `Você foi convidado para: ${eventName}`,
      event.params.eventId,
      groupId
    );

    await sendNotificationToUsers(invitedUids, payload);
  });

export const onTeamsGenerated = onDocumentUpdated(
  `${COLLECTIONS.EVENTS}/{eventId}`,
  async (event) => {
    const before = event.data?.before?.data();
    const after = event.data?.after?.data();
    if (!before || !after) return;

    const teamsBefore = before.teams || {};
    const teamsAfter = after.teams || {};

    const timesGerados =
      Object.keys(teamsBefore).length === 0 &&
      Object.keys(teamsAfter).length > 0;

    if (!timesGerados) return;

    const confirmedUids: string[] = after.confirmedUids || [];
    if (confirmedUids.length === 0) return;

    const payload = buildPayload(
      "🏆 Times Definidos!",
      `Os times para o evento "${after.name}" estão prontos. Venha ver sua equipe!`,
      event.params.eventId,
      after.groupId
    );

    await sendNotificationToUsers(confirmedUids, payload);
  });

export const sendDeadlineReminders = onSchedule(
  { schedule: "every day 09:00", timeZone: TIMEZONE },
  async () => {
    const now = admin.firestore.Timestamp.now();
    const in24h = admin.firestore.Timestamp.fromMillis(
      now.toMillis() + 24 * 60 * 60 * 1000
    );

    const [polls, events] = await Promise.all([
      db
        .collection(COLLECTIONS.EVENTS)
        .where("isPoll", "==", true)
        .where("votingDeadline", ">=", now)
        .where("votingDeadline", "<=", in24h)
        .get(),
      db
        .collection(COLLECTIONS.EVENTS)
        .where("isPoll", "==", false)
        .where("confirmationDeadline", ">=", now)
        .where("confirmationDeadline", "<=", in24h)
        .get(),
    ]);

    const allNotifications: Promise<any>[] = [];

    const processEvent = (
      doc: FirebaseFirestore.QueryDocumentSnapshot,
      title: string,
      bodyTemplate: string
    ) => {
      const event = doc.data();
      const pendingUids = getPendingUsers(event);
      if (pendingUids.length === 0) return;

      const payload = buildPayload(
        title,
        bodyTemplate.replace("{name}", event.name),
        doc.id,
        event.groupId
      );
      allNotifications.push(sendNotificationToUsers(pendingUids, payload));
    };

    polls.forEach((doc) =>
      processEvent(
        doc,
        "⏳ Última chamada para votar!",
        `A votação para o evento "{name}" termina em 24 horas.`
      )
    );

    events.forEach((doc) =>
      processEvent(
        doc,
        "⏳ Última chamada para confirmar!",
        `O prazo para confirmar presença no evento "{name}" termina em 24 horas.`
      )
    );

    await Promise.allSettled(allNotifications);
  }
);

export const createRecurringEventCopies = onSchedule(
  { schedule: "every 1 minutes", timeZone: TIMEZONE },
  async () => {
    const now = admin.firestore.Timestamp.now();
    const recurringEvents = await db
      .collection(COLLECTIONS.EVENTS)
      .where("isRecurring", "==", true)
      .where("eventDate", "<=", now)
      .get();

    await Promise.allSettled(
      recurringEvents.docs.map((doc) => cloneRecurringEventIfNeeded(doc, now))
    );
  }
);

async function getGroupName(groupId: string): Promise<string> {
  try {
    const doc = await db.collection(COLLECTIONS.GROUPS).doc(groupId).get();
    return doc.exists ? doc.data()?.name || "Um grupo" : "Um grupo";
  } catch {
    return "Um grupo";
  }
}

async function cloneRecurringEventIfNeeded(
  eventDoc: FirebaseFirestore.QueryDocumentSnapshot,
  now: FirebaseFirestore.Timestamp
) {
  await db.runTransaction(async (transaction) => {
    const freshDoc = await transaction.get(eventDoc.ref);
    if (!freshDoc.exists) return;

    const eventData = freshDoc.data();
    if (!eventData || eventData.isRecurring !== true) return;
    if (eventData.recurrenceNextEventId || eventData.recurrenceNextCreatedAt) {
      return;
    }

    const rootEventId = eventData.recurrenceRootId || eventDoc.id;
    const rootDoc =
      rootEventId === eventDoc.id
        ? freshDoc
        : await transaction.get(db.collection(COLLECTIONS.EVENTS).doc(rootEventId));

    if (!rootDoc.exists) return;
    const rootData = rootDoc.data();
    if (!rootData || rootData.isRecurring !== true) return;

    const eventDate = eventData.eventDate as FirebaseFirestore.Timestamp | null;
    if (!eventDate) return;

    const eventDurationMinutes =
      typeof eventData.eventDurationMinutes === "number"
        ? eventData.eventDurationMinutes
        : DEFAULT_EVENT_DURATION_MINUTES;
    const eventEndMillis =
      eventDate.toMillis() + eventDurationMinutes * 60 * 1000;
    if (eventEndMillis > now.toMillis()) return;

    const nextEventRef = db.collection(COLLECTIONS.EVENTS).doc();
    const nextEventDate = new Date(
      eventDate.toDate().getTime() + RECURRING_INTERVAL_DAYS * 24 * 60 * 60 * 1000
    );

    const nextEventData = buildRecurringCopy(
      eventData,
      nextEventDate,
      eventDoc.id,
      rootEventId
    );

    transaction.set(nextEventRef, nextEventData);
    transaction.update(eventDoc.ref, {
      recurrenceNextEventId: nextEventRef.id,
      recurrenceNextCreatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  });
}

function buildRecurringCopy(
  eventData: FirebaseFirestore.DocumentData,
  nextEventDate: Date,
  parentEventId: string,
  rootEventId: string
): FirebaseFirestore.DocumentData {
  const nextEventData: FirebaseFirestore.DocumentData = {
    ...eventData,
    eventDate: admin.firestore.Timestamp.fromDate(nextEventDate),
    createdAt: admin.firestore.Timestamp.now(),
    confirmedUids: [],
    declinedUids: [],
    teams: {},
    isRecurring: true,
    recurrenceParentId: parentEventId,
    recurrenceRootId: rootEventId,
    recurrenceNextEventId: null,
    recurrenceNextCreatedAt: null,
  };

  delete nextEventData.record;
  delete nextEventData.recordImageUrl;

  if (eventData.confirmationDeadline instanceof admin.firestore.Timestamp) {
    nextEventData.confirmationDeadline = admin.firestore.Timestamp.fromDate(
      new Date(
        eventData.confirmationDeadline.toDate().getTime() +
          RECURRING_INTERVAL_DAYS * 24 * 60 * 60 * 1000
      )
    );
  }

  if (eventData.votingDeadline instanceof admin.firestore.Timestamp) {
    nextEventData.votingDeadline = admin.firestore.Timestamp.fromDate(
      new Date(
        eventData.votingDeadline.toDate().getTime() +
          RECURRING_INTERVAL_DAYS * 24 * 60 * 60 * 1000
      )
    );
  }

  if (Array.isArray(eventData.pollOptions)) {
    nextEventData.pollOptions = eventData.pollOptions.map((option: any) => ({
      dateTime: admin.firestore.Timestamp.fromDate(
        new Date(
          option.dateTime.toDate().getTime() +
            RECURRING_INTERVAL_DAYS * 24 * 60 * 60 * 1000
        )
      ),
      votes: [],
    }));
  }

  return nextEventData;
}

function buildPayload(
  title: string,
  body: string,
  eventId: string,
  groupId: string
): admin.messaging.MessagingPayload {
  return {
    notification: { title, body },
    data: { eventId, groupId },
  };
}

function getPendingUsers(eventData: FirebaseFirestore.DocumentData): string[] {
  const invited: string[] = eventData.invitedUids || [];
  const confirmed: string[] = eventData.confirmedUids || [];
  const declined: string[] = eventData.declinedUids || [];

  let pollVoters: string[] = [];
  if (eventData.isPoll) {
    const votersSet = new Set<string>();
    (eventData.pollOptions || []).forEach((opt: any) =>
      (opt.votes || []).forEach((uid: string) => votersSet.add(uid))
    );
    pollVoters = Array.from(votersSet);
  }

  return invited.filter(
    (uid) =>
      !confirmed.includes(uid) &&
      !declined.includes(uid) &&
      (!eventData.isPoll || !pollVoters.includes(uid))
  );
}

async function sendNotificationToUsers(
  uids: string[],
  payload: admin.messaging.MessagingPayload
) {
  if (uids.length === 0) return;

  try {
    const usersSnap = await db
      .collection(COLLECTIONS.USERS)
      .where(admin.firestore.FieldPath.documentId(), "in", uids)
      .get();
      
    const tokensToUserMap = new Map<string, string>();
    usersSnap.docs.forEach((doc) => {
      const tokens = (doc.data().fcmTokens as string[]) || [];
      tokens.forEach((token) => {
        tokensToUserMap.set(token, doc.id);
      });
    });

    const tokens = Array.from(tokensToUserMap.keys());
    if (tokens.length === 0) return;

    const response = await fcm.sendEachForMulticast({
      tokens,
      notification: payload.notification,
      data: payload.data,
    });

    await logAndCleanupTokens(tokensToUserMap, response);
  } catch (e) {
    console.error("Erro ao enviar notificações:", e);
  }
}

async function logAndCleanupTokens(
  tokensMap: Map<string, string>,
  response: admin.messaging.BatchResponse
) {
  const tokensToDelete: Map<string, string[]> = new Map<string, string[]>();

  response.responses.forEach((res, i) => {
    const token = Array.from(tokensMap.keys())[i];
    const userId = tokensMap.get(token);

    if (!userId) return;

    if (res.error) {
      console.error(`❌ Erro token ${token.slice(0, 10)}...:`, res.error.message);
      if (
        res.error.code === "messaging/registration-token-not-registered" ||
        res.error.code === "messaging/invalid-registration-token"
      ) {
        if (!tokensToDelete.has(userId)) {
          tokensToDelete.set(userId, []);
        }
        tokensToDelete.get(userId)!.push(token);
      }
    } else {
      console.log(`✅ Notificação enviada para token ${token.slice(0, 10)}... (UserID: ${userId})`);
    }
  });

  if (tokensToDelete.size > 0) {
    console.log("Iniciando limpeza de tokens inválidos...");
    const cleanupPromises: Promise<any>[] = [];
    
    tokensToDelete.forEach((tokens, userId) => {
      const userRef = db.collection(COLLECTIONS.USERS).doc(userId);
      cleanupPromises.push(
        userRef.update({
          fcmTokens: admin.firestore.FieldValue.arrayRemove(...tokens),
        })
      );
    });

    await Promise.allSettled(cleanupPromises);
    console.log("Limpeza de tokens concluída.");
  }
}