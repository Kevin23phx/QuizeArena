# Contrat Auth, Tentatives, Résultats, Classement — PROPOSITION (à valider par le groupe)

L'app Flutter est codée sur ce contrat. Mêmes conventions que Courses : préfixe `/api/v1`,
enveloppe `{ "data": ... }` (liste : `+ "meta": {page, limit, total}`), erreurs
`{ "error": { "code", "message", "details": [ {field, message} ] } }`.

## Auth (routes publiques : pas de jeton, pas de refresh automatique)
| Méthode | Chemin | Corps | Succès | Erreurs |
|---|---|---|---|---|
| POST | `/auth/login` | `{email, password}` | 200 `{data: Session}` | 401 identifiants, 422 |
| POST | `/auth/register` | `{name, email, password}` (compte ÉTUDIANT) | 201 `{data: Session}` | 422 (e-mail pris : `details[email]`) |
| POST | `/auth/refresh` | `{refreshToken}` | 200 `{data: {accessToken, refreshToken}}` | 401 |

`Session` = `{ accessToken, refreshToken, user: { id, name, email, role: "teacher"|"student" } }`.
Mot de passe : 8 caractères minimum. Comptes enseignant créés par invitation/seed.

## Tentatives (étudiant membre du cours, quiz publié et ouvert)
| Méthode | Chemin | Succès | Erreurs |
|---|---|---|---|
| POST | `/quizzes/{quizId}/attempts` | 201 nouvelle / **200 reprise** `{data: Attempt}` | 403 fermé, 404, **409 déjà soumise** |
| PUT | `/attempts/{id}/answers/{questionId}` `{choiceIndex}` | 204 | 403, 404, 409 soumise/expirée |
| POST | `/attempts/{id}/submit` `{answers:[{questionId, choiceIndex}]}` | 200 `{data: AttemptResult}` (**idempotent**) | 403, 404 |
| GET | `/quizzes/{quizId}/attempts/me/result` | 200 `{data: AttemptResult}` | 404 aucune tentative soumise |

`Attempt` = `{ id, quizId, quizTitle, startedAt, expiresAt, serverTime, questions:[{id,text,choices,points}], answers:[{questionId,choiceIndex}] }`
→ **jamais de `correctIndex`**. `serverTime` sert à corriger le décalage d'horloge du téléphone.

`AttemptResult` = `{ attemptId, quizId, quizTitle, score, maxScore, durationSeconds, expired, rank, participants, details:[{questionId,text,choices,correctIndex,selectedIndex,points,pointsEarned}] }`
→ `correctIndex` n'apparaît qu'ici, donc **après soumission**.

Règles serveur : heure de début/fin, durée, unicité `(quizId, studentId)` et note décidées par le serveur.
Après `expiresAt` + marge (5 s) : seules les réponses déjà enregistrées comptent, `expired: true`.
Une seconde soumission renvoie le même résultat (pas de seconde correction).

## Résultats (enseignant propriétaire du cours ; 403/404 sinon)
- `GET /quizzes/{id}/results/summary` → `{quizTitle, attemptCount, averageScore, maxScore}`
- `GET /quizzes/{id}/results?page&limit&q` → liste paginée `{studentId, studentName, score, maxScore}` (q = filtre par nom)
- `GET /quizzes/{id}/results/questions` → `[{questionId, text, order, correctCount, answeredCount}]`

## Classement (enseignant propriétaire ou étudiant membre)
- `GET /quizzes/{id}/leaderboard` → `{quizTitle, maxScore, entries:[{rank, studentId, displayName, score, isMe}], me: entry|null}`
- Rang « compétition » : égalité = même rang, rang suivant sauté. `me` = entrée de l'appelant.
- **Live** : l'app interroge toutes les 5 s (polling). Si l'API fournit SSE/WebSocket, seul
  `LeaderboardRepositoryImpl.watch` change.

## Questions ouvertes
1. Choix unique confirmé ? Barème : somme des `points` des bonnes réponses.
2. Égalités : départage éventuel par durée (non implémenté, rang identique).
3. Nouvelle tentative autorisée ? (non prévu : une tentative par étudiant et quiz).
4. Coupure réseau : reprise via `POST attempts` (200) qui renvoie les réponses déjà enregistrées.
