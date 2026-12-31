const admin = require("firebase-admin");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");

admin.initializeApp();

const db = admin.firestore();

// =========================
// Helpers
// =========================
function normalizarTexto(v) {
  return String(v ?? "")
    .trim()
    .toLowerCase();
}

function inicioDoDia(date) {
  return new Date(
    date.getFullYear(),
    date.getMonth(),
    date.getDate(),
    0,
    0,
    0,
    0,
  );
}

function fimDoDia(date) {
  return new Date(
    date.getFullYear(),
    date.getMonth(),
    date.getDate(),
    23,
    59,
    59,
    999,
  );
}

function mesmoDia(dateA, dateB) {
  return (
    dateA.getFullYear() === dateB.getFullYear() &&
    dateA.getMonth() === dateB.getMonth() &&
    dateA.getDate() === dateB.getDate()
  );
}

function toDate(v) {
  if (!v) return null;
  if (typeof v.toDate === "function") return v.toDate();
  if (v instanceof Date) return v;
  return null;
}

// =========================
// Decide se vira PUSH
// =========================
function deveEnviarPush(notif, userData) {
  const tipo = normalizarTexto(notif.tipo);
  const role = normalizarTexto(userData.role);

  if (tipo === "manutencao" && role === "morador") return false;
  if (tipo === "assembleia" && role === "morador") return false;

  if (tipo === "aviso") return true;
  if (tipo === "enquete" && role === "morador") return true;
  if (tipo === "correspondencia" && role === "morador") return true;
  if (tipo === "manutencao" && role === "sindico") return true;
  if (tipo === "reserva" && role === "morador") return true;

  return false;
}

// =========================
// Título amigável
// =========================
function montarTitulo(tipo, subtipo = "") {
  const t = normalizarTexto(tipo);
  const s = normalizarTexto(subtipo);

  if (t === "manutencao") {
    if (s === "um_dia_antes") return "🔧 Manutenções preventivas vencem amanhã";
    if (s === "no_dia") return "⚠️ Manutenções preventivas vencem hoje";
    if (s === "atrasado") return "🚨 Manutenções preventivas pendentes";
    return "🔧 Lembrete de manutenção preventiva";
  }

  if (t === "reserva") {
    if (s === "um_dia_antes") return "📅 Sua reserva é amanhã";
    if (s === "no_dia") return "📍 Sua reserva é hoje";
    return "📅 Lembrete de reserva";
  }

  switch (t) {
    case "aviso":
      return "📢 Novo aviso do condomínio";
    case "assembleia":
      return "🏛️ Nova assembleia agendada";
    case "correspondencia":
      return "📦 Nova correspondência";
    case "enquete":
      return "🗳️ Nova enquete disponível";
    case "reclamacao":
      return "⚠️ Nova reclamação de morador";
    default:
      return "Nova notificação";
  }
}

// =========================
// Mensagem amigável
// =========================
function montarMensagem(notif) {
  const tipo = normalizarTexto(notif.tipo);

  if (tipo === "reclamacao") {
    return notif.titulo || "Abrir para visualizar";
  }

  if (tipo === "correspondencia") {
    return (
      notif.descricao || notif.titulo || "Você recebeu uma correspondência"
    );
  }

  if (tipo === "enquete") {
    return notif.titulo || notif.descricao || "Participe da nova enquete";
  }

  if (tipo === "aviso") {
    return notif.titulo || notif.descricao || "Abra para visualizar";
  }

  if (tipo === "assembleia") {
    return (
      notif.descricao || notif.titulo || "Abra para visualizar a assembleia"
    );
  }

  if (tipo === "manutencao") {
    return (
      notif.descricao ||
      notif.titulo ||
      "A manutenção preventiva precisa ser atualizada."
    );
  }

  if (tipo === "reserva") {
    return notif.descricao || notif.titulo || "Você tem uma reserva próxima.";
  }

  return notif.titulo || notif.descricao || "";
}

// =========================
// PUSH ao criar notificação
// =========================
exports.enviarPushNovaNotificacao = onDocumentCreated(
  {
    document: "users/{userId}/notificacoes/{notifId}",
    region: "southamerica-east1",
  },
  async (event) => {
    const notif = event.data?.data();
    const userId = event.params.userId;

    if (!notif) return;

    const userDoc = await db.collection("users").doc(userId).get();
    if (!userDoc.exists) return;

    const userData = userDoc.data() || {};
    const token = userData.pushToken;

    if (!token) {
      console.log("Usuário sem pushToken:", userId);
      return;
    }

    if (!deveEnviarPush(notif, userData)) {
      console.log("Notificação apenas interna:", notif.tipo, "->", userId);
      return;
    }

    const subtipo = String(notif.subtipo ?? "");
    const title = montarTitulo(notif.tipo, subtipo);
    const body = montarMensagem(notif);

    const message = {
      token,
      notification: {
        title,
        body,
      },
      data: {
        title,
        body,
        tipo: String(notif.tipo ?? ""),
        subtipo: subtipo,
        refId: String(notif.refId ?? ""),
        rota: String(notif.rota ?? ""),
      },
      android: {
        priority: "high",
        notification: {
          channelId: "condominus_channel",
          sound: "default",
        },
      },
      apns: {
        payload: {
          aps: {
            sound: "default",
          },
        },
      },
    };

    try {
      await admin.messaging().send(message);
      console.log("Push enviado:", notif.tipo, "->", userId);
    } catch (e) {
      console.log("Erro ao enviar push:", e);
    }
  },
);

// =========================
// Scheduler de manutenção preventiva
// resumo: amanhã / hoje / atrasadas
// =========================
exports.verificarLembretesManutencaoPreventiva = onSchedule(
  {
    schedule: "every 15 minutes",
    timeZone: "America/Sao_Paulo",
    region: "southamerica-east1",
  },
  async () => {
    try {
      const agora = new Date();
      const hojeInicio = inicioDoDia(agora);
      const hojeFim = fimDoDia(agora);

      const amanha = new Date(agora);
      amanha.setDate(amanha.getDate() + 1);
      const amanhaInicio = inicioDoDia(amanha);
      const amanhaFim = fimDoDia(amanha);

      const snap = await db
        .collection("manutencao")
        .where("tipo", "==", "preventiva")
        .where("lembreteAtivo", "==", true)
        .get();

      if (snap.empty) {
        console.log("Nenhuma manutenção preventiva cadastrada para verificar.");
        return;
      }

      const agrupadoPorCond = {};
      const batchesAtualizacao = [];

      for (const doc of snap.docs) {
        const data = doc.data() || {};

        const cond = String(data.cond ?? "").trim();
        const tituloManutencao = String(data.titulo ?? "Manutenção preventiva");
        const proximoLembreteEm = toDate(data.proximoLembreteEm);

        const ultimoAvisoUmDiaAntesEm = toDate(data.ultimoAvisoUmDiaAntesEm);
        const ultimoAvisoNoDiaEm = toDate(data.ultimoAvisoNoDiaEm);
        const ultimoAvisoAtrasadoEm = toDate(data.ultimoAvisoAtrasadoEm);

        if (!cond || !proximoLembreteEm) continue;

        let tipoAviso = null;

        if (
          proximoLembreteEm >= amanhaInicio &&
          proximoLembreteEm <= amanhaFim &&
          !(ultimoAvisoUmDiaAntesEm && mesmoDia(ultimoAvisoUmDiaAntesEm, agora))
        ) {
          tipoAviso = "um_dia_antes";
        } else if (
          proximoLembreteEm >= hojeInicio &&
          proximoLembreteEm <= hojeFim &&
          !(ultimoAvisoNoDiaEm && mesmoDia(ultimoAvisoNoDiaEm, agora))
        ) {
          tipoAviso = "no_dia";
        } else if (
          proximoLembreteEm < hojeInicio &&
          !(ultimoAvisoAtrasadoEm && mesmoDia(ultimoAvisoAtrasadoEm, agora))
        ) {
          tipoAviso = "atrasado";
        }

        if (!tipoAviso) continue;

        if (!agrupadoPorCond[cond]) {
          agrupadoPorCond[cond] = {
            um_dia_antes: [],
            no_dia: [],
            atrasado: [],
          };
        }

        agrupadoPorCond[cond][tipoAviso].push({
          id: doc.id,
          titulo: tituloManutencao,
          ref: doc.ref,
        });

        const updateData = {
          ultimoLembreteEnviadoEm: admin.firestore.FieldValue.serverTimestamp(),
          atualizadoEm: admin.firestore.FieldValue.serverTimestamp(),
        };

        if (tipoAviso === "um_dia_antes") {
          updateData.ultimoAvisoUmDiaAntesEm =
            admin.firestore.FieldValue.serverTimestamp();
        }

        if (tipoAviso === "no_dia") {
          updateData.ultimoAvisoNoDiaEm =
            admin.firestore.FieldValue.serverTimestamp();
        }

        if (tipoAviso === "atrasado") {
          updateData.ultimoAvisoAtrasadoEm =
            admin.firestore.FieldValue.serverTimestamp();
        }

        batchesAtualizacao.push({ ref: doc.ref, data: updateData });
      }

      for (const item of batchesAtualizacao) {
        await item.ref.update(item.data);
      }

      const conds = Object.keys(agrupadoPorCond);

      for (const cond of conds) {
        const usersSnap = await db
          .collection("users")
          .where("cond", "==", cond)
          .get();

        const sindicos = usersSnap.docs.filter((u) => {
          const role = normalizarTexto(u.data().role);
          return role === "sindico";
        });

        if (!sindicos.length) continue;

        const grupo = agrupadoPorCond[cond];

        for (const sindico of sindicos) {
          const batchNotif = db.batch();

          if (grupo.um_dia_antes.length) {
            const notifRef = db
              .collection("users")
              .doc(sindico.id)
              .collection("notificacoes")
              .doc();

            batchNotif.set(notifRef, {
              titulo: "Manutenções preventivas vencem amanhã",
              descricao: `Você tem ${grupo.um_dia_antes.length} manutenção(ões) preventiva(s) vencendo amanhã. Verifique e programe as atualizações.`,
              tipo: "manutencao",
              subtipo: "um_dia_antes",
              vista: false,
              lida: false,
              criadoEm: admin.firestore.FieldValue.serverTimestamp(),
              rota: "/manutencao",
              refId: "",
            });
          }

          if (grupo.no_dia.length) {
            const notifRef = db
              .collection("users")
              .doc(sindico.id)
              .collection("notificacoes")
              .doc();

            batchNotif.set(notifRef, {
              titulo: "Manutenções preventivas vencem hoje",
              descricao: `Você tem ${grupo.no_dia.length} manutenção(ões) preventiva(s) vencendo hoje. Atualize-as para manter o controle em dia.`,
              tipo: "manutencao",
              subtipo: "no_dia",
              vista: false,
              lida: false,
              criadoEm: admin.firestore.FieldValue.serverTimestamp(),
              rota: "/manutencao",
              refId: "",
            });
          }

          if (grupo.atrasado.length) {
            const notifRef = db
              .collection("users")
              .doc(sindico.id)
              .collection("notificacoes")
              .doc();

            batchNotif.set(notifRef, {
              titulo: "Manutenções preventivas pendentes",
              descricao: `Você tem ${grupo.atrasado.length} manutenção(ões) preventiva(s) sem atualização. Revise as pendências atrasadas.`,
              tipo: "manutencao",
              subtipo: "atrasado",
              vista: false,
              lida: false,
              criadoEm: admin.firestore.FieldValue.serverTimestamp(),
              rota: "/manutencao",
              refId: "",
            });
          }

          await batchNotif.commit();
        }
      }

      console.log("Resumo de notificações preventivas enviado com sucesso.");
    } catch (e) {
      console.error("Erro ao verificar lembretes de manutenção preventiva:", e);
    }
  },
);

// =========================
// Scheduler de reservas
// 1 dia antes / no dia / expirada
// =========================
exports.verificarLembretesReservas = onSchedule(
  {
    schedule: "every 15 minutes",
    timeZone: "America/Sao_Paulo",
    region: "southamerica-east1",
  },
  async () => {
    try {
      const agora = new Date();
      const hojeInicio = inicioDoDia(agora);
      const hojeFim = fimDoDia(agora);

      const amanha = new Date(agora);
      amanha.setDate(amanha.getDate() + 1);
      const amanhaInicio = inicioDoDia(amanha);
      const amanhaFim = fimDoDia(amanha);

      const snap = await db
        .collection("reservas")
        .where("status", "==", "ativa")
        .get();

      if (snap.empty) {
        console.log("Nenhuma reserva ativa para verificar.");
        return;
      }

      console.log(`Verificando ${snap.size} reserva(s) ativa(s).`);

      for (const doc of snap.docs) {
        const data = doc.data() || {};

        const moradorId = String(data.moradorId ?? "").trim();
        const recursoNome = String(data.recursoNome ?? "Reserva").trim();
        const tipoReserva = String(data.tipo ?? "").trim();
        const periodoInicio = String(data.periodoInicio ?? "").trim();
        const periodoFim = String(data.periodoFim ?? "").trim();

        const dataReserva = toDate(data.data);

        const ultimoAvisoUmDiaAntesEm = toDate(data.ultimoAvisoUmDiaAntesEm);
        const ultimoAvisoNoDiaEm = toDate(data.ultimoAvisoNoDiaEm);

        if (!moradorId || !dataReserva) {
          console.log(`Reserva ${doc.id} ignorada: sem moradorId ou sem data.`);
          continue;
        }

        const userDoc = await db.collection("users").doc(moradorId).get();
        if (!userDoc.exists) {
          console.log(
            `Reserva ${doc.id}: usuário ${moradorId} não encontrado.`,
          );
          continue;
        }

        const userData = userDoc.data() || {};
        const role = normalizarTexto(userData.role);

        if (role !== "morador") {
          console.log(
            `Reserva ${doc.id}: moradorId=${moradorId} pertence a role=${role}. Ignorada.`,
          );
          continue;
        }

        let tipoAviso = null;
        let tituloNotif = "";
        let descricao = "";

        const periodoLabel =
          tipoReserva === "dia"
            ? "dia inteiro"
            : periodoInicio && periodoFim
              ? `${periodoInicio} até ${periodoFim}`
              : "horário reservado";

        if (
          dataReserva >= amanhaInicio &&
          dataReserva <= amanhaFim &&
          !(ultimoAvisoUmDiaAntesEm && mesmoDia(ultimoAvisoUmDiaAntesEm, agora))
        ) {
          tipoAviso = "um_dia_antes";
          tituloNotif = "Sua reserva é amanhã";
          descricao =
            `Sua reserva de "${recursoNome}" acontece amanhã ` +
            `(${periodoLabel}).`;
        } else if (
          dataReserva >= hojeInicio &&
          dataReserva <= hojeFim &&
          !(ultimoAvisoNoDiaEm && mesmoDia(ultimoAvisoNoDiaEm, agora))
        ) {
          tipoAviso = "no_dia";
          tituloNotif = "Sua reserva é hoje";
          descricao =
            `Hoje é o dia da sua reserva de "${recursoNome}" ` +
            `(${periodoLabel}).`;
        }

        const batch = db.batch();

        if (tipoAviso) {
          const notifRef = db
            .collection("users")
            .doc(moradorId)
            .collection("notificacoes")
            .doc();

          batch.set(notifRef, {
            titulo: tituloNotif,
            descricao,
            tipo: "reserva",
            subtipo: tipoAviso,
            vista: false,
            lida: false,
            criadoEm: admin.firestore.FieldValue.serverTimestamp(),
            refId: doc.id,
            rota: "/reservas",
          });

          if (tipoAviso === "um_dia_antes") {
            batch.update(doc.ref, {
              ultimoAvisoUmDiaAntesEm:
                admin.firestore.FieldValue.serverTimestamp(),
              atualizadoEm: admin.firestore.FieldValue.serverTimestamp(),
            });
          }

          if (tipoAviso === "no_dia") {
            batch.update(doc.ref, {
              ultimoAvisoNoDiaEm: admin.firestore.FieldValue.serverTimestamp(),
              atualizadoEm: admin.firestore.FieldValue.serverTimestamp(),
            });
          }
        }

        if (dataReserva < hojeInicio) {
          batch.update(doc.ref, {
            status: "expirada",
            expiradaEm: admin.firestore.FieldValue.serverTimestamp(),
            atualizadoEm: admin.firestore.FieldValue.serverTimestamp(),
          });
        }

        await batch.commit();
      }

      console.log("Verificação de reservas concluída.");
    } catch (e) {
      console.error("Erro ao verificar lembretes de reservas:", e);
    }
  },
);

// =========================
// Inativar condomínios vencidos
// =========================
exports.inativarCondominiosVencidos = onSchedule(
  {
    schedule: "every day 06:00",
    timeZone: "America/Sao_Paulo",
    region: "southamerica-east1",
  },
  async () => {
    try {
      const hoje = new Date();
      hoje.setHours(0, 0, 0, 0);

      const snap = await db.collection("condominios").get();

      if (snap.empty) {
        console.log("Nenhum condomínio encontrado.");
        return;
      }

      console.log(`Verificando ${snap.size} condomínio(s).`);

      const batch = db.batch();
      let alterou = false;

      for (const doc of snap.docs) {
        const data = doc.data() || {};

        if (!data.contratoFim) {
          console.log(`Condomínio ${doc.id} sem contratoFim.`);
          continue;
        }

        const fim = new Date(`${data.contratoFim}T00:00:00`);

        if (Number.isNaN(fim.getTime())) {
          console.log(
            `Data inválida no condomínio ${doc.id}:`,
            data.contratoFim,
          );
          continue;
        }

        const limite = new Date(fim);
        limite.setDate(limite.getDate() + 1);

        const deveFicarAtivo = limite > hoje;

        if (data.ativo !== deveFicarAtivo) {
          batch.update(doc.ref, {
            ativo: deveFicarAtivo,
            atualizadoEm: admin.firestore.FieldValue.serverTimestamp(),
          });

          alterou = true;

          console.log(
            `Condomínio ${doc.id} atualizado para ativo=${deveFicarAtivo}.`,
          );
        }
      }

      if (alterou) {
        await batch.commit();
      }

      console.log("Verificação concluída.");
    } catch (e) {
      console.error("Erro ao atualizar status dos condomínios:", e);
    }
  },
);
