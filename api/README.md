# QuizArena API

L’API fournit le serveur Express, la validation de configuration, MongoDB, les routes de santé, l’authentification, les opérations de cours (édition, adhésion et liste des membres), les quiz/questions (brouillons éditables, publication, clôture), les tentatives avec timer de 10 secondes par question et correction serveur, les résultats enseignant et le classement, ainsi que le compte courant (`/me`), les demandes de rôle et l’espace administrateur (`/admin/*`).

## Prérequis

- Node.js 24 ou plus récent
- npm
- MongoDB local ou une URI MongoDB Atlas

## Démarrage local

```bash
cp .env.example .env
npm install
npm run dev
```

Avant de démarrer, générez une valeur privée pour `JWT_ACCESS_SECRET` avec `openssl rand -base64 32`, puis placez-la dans votre fichier `.env`. Ne partagez pas cette valeur et ne la commitez pas.

Le serveur démarre sur le port défini par `PORT` (3000 par défaut). Vérifier :

- `GET http://localhost:3000/api/v1/health` : le processus répond.
- `GET http://localhost:3000/api/v1/ready` : le processus répond et MongoDB est connecté.
- `GET http://localhost:3000/` : redirige vers Swagger.
- `GET http://localhost:3000/api-docs/` : interface Swagger interactive.
- `GET http://localhost:3000/openapi.yaml` : contrat OpenAPI brut.

## Déploiement sur Render

Le fichier `../render.yaml` configure l'API comme service Node gratuit. Pour le déployer :

1. Créez une base MongoDB Atlas et un utilisateur dédié à l'application.
2. Dans Render, choisissez **New > Blueprint**, connectez le dépôt et appliquez la configuration trouvée dans `render.yaml`.
3. Lors de la création du service, fournissez `MONGODB_URI` avec l'URI Atlas (par exemple `mongodb+srv://...`). Render génère `JWT_ACCESS_SECRET`; les autres variables sont définies par le Blueprint.
4. Dans Render, relevez les plages IP sortantes du service (Connect > Outbound), puis autorisez ces plages CIDR uniquement dans l'accès réseau Atlas. N'ouvrez pas l'accès à toutes les IPs (`0.0.0.0/0`).
5. Après le déploiement, vérifiez `https://<nom-du-service>.onrender.com/api/v1/health`, puis `/api/v1/ready` pour confirmer la connexion à MongoDB. Utilisez un mot de passe fort et n'exposez jamais l'URI de connexion.
6. La racine `https://quizarena-api-0glu.onrender.com/` redirige vers Swagger. L'interface est aussi disponible directement sur `/api-docs/`; le contrat brut est servi sur `/openapi.yaml`.

Le service gratuit peut s'endormir après une période d'inactivité, ce qui entraîne un délai au premier appel. `CORS_ORIGIN` vaut `*` pour permettre les clients mobiles; si vous hébergez aussi Flutter Web, remplacez cette valeur dans Render par l'origine exacte du site web.

## Commandes

- `npm run dev` : serveur de développement avec redémarrage automatique.
- `npm run typecheck` : vérifie les types TypeScript sans générer de fichiers.
- `npm run build` : compile `src/` dans `dist/`.
- `npm start` : démarre la version compilée.
- `npm test` : lance les tests d’intégration; ils exigent la base MongoDB dédiée `quizarena_test`.
- `npm run seed` : insère des comptes de démonstration (`teacher@quizarena.local`, `student1@quizarena.local`, `student2@quizarena.local`, `admin@quizarena.local`), un cours (`DEMO2026`) et un quiz publié. Le compte admin n'est créé que par ce seed : aucun endpoint ne permet d'attribuer ou de modifier le rôle `admin`.
- `npm run promote-teacher -- <email>` : passe un compte existant au rôle `teacher` (aucun endpoint HTTP public ne permet de s’auto-attribuer ce rôle).

## Tests d’intégration

Copier `.env.test.example` sous `.env.test`, vérifier que MongoDB local est actif, puis exécuter `npm test`. Les tests effacent et recréent les données dans `quizarena_test`; ne configure pas cette URI vers une base de développement ou de production.

Les contrats des routes se trouvent dans `../docs/openapi.yaml`.

## Flux d'authentification

1. `POST /api/v1/auth/register` crée un compte étudiant avec `name`, `email` et `password`.
2. `POST /api/v1/auth/login` renvoie `accessToken`, `refreshToken`, le rôle et les informations publiques de l'utilisateur.
3. `POST /api/v1/auth/refresh` accepte le refresh token actuel et le remplace par une nouvelle paire.
4. `POST /api/v1/auth/logout` révoque la session associée au refresh token.

Le refresh token ne doit jamais être placé dans un header d'authorization. Il est réservé au corps de `/auth/refresh`; l'access token est envoyé via `Authorization: Bearer <token>`.

## Compte, demande enseignant et espace admin

Le contrat est dans `app/docs/contrat-admin-proposition.md` (zip v4). Points clés :

1. `POST /auth/register` crée toujours un `student` ; le champ `role` est refusé (422).
2. Le rôle est **relu dans MongoDB à chaque requête** (`requireAuthentication`), pas copié du jeton : une décision admin est donc effective immédiatement, même avec un jeton déjà émis. L'app se réaligne en appelant `GET /api/v1/me`.
3. Un étudiant demande le statut avec `POST /api/v1/me/role-request` ; une seule demande `pending` à la fois, et une nouvelle demande est possible après un refus.
4. L'admin liste et décide via `GET /admin/role-requests`, `POST /admin/role-requests/{id}/decision`, `GET /admin/users` et `PATCH /admin/users/{id}/role`. Toutes ces routes répondent 403 à un étudiant ou un enseignant.
5. Aucune réponse admin ne contient `passwordHash`, `accessToken` ni `refreshToken`. Le rôle cible d'un `PATCH` est limité à `student|teacher`.

Note MongoDB : le serveur local est en `standalone`, donc les transactions multi-documents Mongoose ne sont pas disponibles. L'acceptation utilise une mise à jour conditionnelle de la demande (un seul gagnant sous concurrence), puis la promotion ; en cas d'échec de la promotion, la décision est annulée.

Ne jamais committer `.env`. Ajouter les prochaines variables à `.env.example` avec des valeurs d’exemple non secrètes.
