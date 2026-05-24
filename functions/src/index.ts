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

async function getGroupName(groupId: string): Promise<string> {
  try {
    const doc = await db.collection(COLLECTIONS.GROUPS).doc(groupId).get();
    return doc.exists ? doc.data()?.name || "Um grupo" : "Um grupo";
  } catch {
    return "Um grupo";
  }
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