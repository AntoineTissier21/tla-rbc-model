----------------------------- MODULE RBC_Model_SoM -----------------------------
EXTENDS Naturals, TLC

(*
  Modèle simplifié RBC - Start of Mission
  Etats :
    - "NoTrain"
    - "Connected"
    - "SR"
    - "OS"
*)

VARIABLES
    state,
    session_established,
    train_identified,
    train_accepted,
    position_confirmed,
    Q_STATUS,
    inWakeupZone,
    orientationOK,
    MA_request

(***************************************************************************)
\* Etat initial
Init ==
    /\ state = "NoTrain"
    /\ session_established = FALSE
    /\ train_identified = FALSE
    /\ train_accepted = FALSE
    /\ position_confirmed = FALSE
    /\ Q_STATUS \in {"Valid", "Invalid", "Unknown"}
    /\ inWakeupZone = FALSE
    /\ orientationOK = FALSE
    /\ MA_request = FALSE

(***************************************************************************)
\* Etats
IsNoTrain == state = "NoTrain"
IsConnected == state = "Connected"
IsSR == state = "SR"
IsOS == state = "OS"

(***************************************************************************)
\* 1. Etablissement de session radio
EstablishSession ==
    /\ IsNoTrain
    /\ session_established' = TRUE
    /\ train_identified' = TRUE
    /\ state' = "Connected"
    /\ UNCHANGED << train_accepted, position_confirmed, Q_STATUS,
                    inWakeupZone, orientationOK, MA_request >>

(***************************************************************************)
\* 2. Réception du rapport de position (Principe 2 DORSS)
ReceivePosition ==
    /\ IsConnected
    /\ \E s \in {"Valid","Invalid","Unknown"} :
        /\ Q_STATUS' = s
        /\ IF s = "Valid" THEN
              /\ position_confirmed' = TRUE
              /\ train_accepted' = TRUE
           ELSE
              /\ position_confirmed' = FALSE
              /\ train_accepted' = TRUE
    /\ state' = "Connected"
    /\ UNCHANGED << session_established, train_identified,
                    inWakeupZone, orientationOK, MA_request >>

(***************************************************************************)
\* 3. Décision SR
MARequestToSR ==
    /\ IsConnected
    /\ MA_request = TRUE
    /\ train_accepted = TRUE
    /\ ( position_confirmed = FALSE
        \/ inWakeupZone = FALSE
        \/ orientationOK = FALSE )
    /\ state' = "SR"
    /\ UNCHANGED << session_established, train_identified, train_accepted,
                    position_confirmed, Q_STATUS,
                    inWakeupZone, orientationOK, MA_request >>

(***************************************************************************)
\* 4. Décision OS
MARequestToOS ==
    /\ IsConnected
    /\ MA_request = TRUE
    /\ train_accepted = TRUE
    /\ position_confirmed = FALSE
    /\ inWakeupZone = TRUE
    /\ orientationOK = TRUE
    /\ state' = "OS"
    /\ UNCHANGED << session_established, train_identified, train_accepted,
                    position_confirmed, Q_STATUS,
                    inWakeupZone, orientationOK, MA_request >>

(***************************************************************************)
\* 5. Reset (exploration)
Reset ==
    /\ state # "NoTrain"
    /\ state' = "NoTrain"
    /\ session_established' = FALSE
    /\ train_identified' = FALSE
    /\ train_accepted' = FALSE
    /\ position_confirmed' = FALSE
    /\ Q_STATUS' \in {"Valid", "Invalid", "Unknown"}
    /\ inWakeupZone' = FALSE
    /\ orientationOK' = FALSE
    /\ MA_request' = FALSE

(***************************************************************************)
\* Transition globale
Next ==
    EstablishSession
    \/ ReceivePosition
    \/ MARequestToSR
    \/ MARequestToOS
    \/ Reset

(***************************************************************************)
\* =========================
\* PROPRIETES DE SECURITE
\* =========================

\* 1. OS uniquement si conditions remplies
InvPositionWhenOS ==
    (state = "OS") => position_confirmed = TRUE

InvZoneWhenOS ==
    (state = "OS") => inWakeupZone = TRUE

InvOriWhenOS ==
    (state = "OS") => orientationOK = TRUE

\* 2. Pas de décision sans train accepté
InvDecisionRequiresAcceptance ==
    (state = "SR" \/ state = "OS") =>
        train_accepted = TRUE

\* 3. Pas de connexion sans session + identification
InvConnectedImpliesSessionIdentified ==
    (state = "Connected") =>
        (session_established = TRUE /\ train_identified = TRUE)

\* 4. Complétude décisionnelle (tous les cas couverts)
InvDecisionCompleteness ==
    (state = "Connected" /\ MA_request = TRUE /\ train_accepted = TRUE)
    =>
    ( (position_confirmed = TRUE /\ inWakeupZone = TRUE /\ orientationOK = TRUE)
      \/ (position_confirmed = FALSE \/ inWakeupZone = FALSE \/ orientationOK = FALSE)
    )


(***************************************************************************)
\* Spécification
Spec ==
    Init /\ [][Next]_<<state, session_established, train_identified,
                      train_accepted, position_confirmed,
                      Q_STATUS, inWakeupZone, orientationOK, MA_request>>

=============================================================================