# QuizArena (T17) — Application de quiz de classe

> **QuizArena** est une application mobile de quiz en classe permettant aux enseignants de créer des cours et des quiz chronométrés, et aux étudiants de rejoindre un cours via un code, de passer les évaluations et de consulter leurs résultats et le classement en temps réel.

---

## 👥 Équipe et rôles

| Membre | Rôle principal | Responsabilités clés |
|---|---|---|
| **TOE Kevin** | Lead / Intégration | Planning, issue board, authentification API & Flutter, garde de navigation |
| **ZONGO Sadeck** | Référent API / Sécurité | Modèle MongoDB, sécurité, autorisations, endpoints cours & adhésions |
| **ZONGO Bethsalee** | Référent App / Architecture | Clean Architecture feature-first, DI (`get_it`), navigation (`go_router`), quiz & questions |
| **YAMEGO Hyacinthe** | App / Produit & UX | Écrans Flutter, parcours utilisateur, états (`StateView`), formulaires |
| **KYEMTORE Gloria** | Qualité / Tests / Release | Pipeline CI, stratégie de tests, tentatives, correction serveur, classement, APK release |

---

## 🔗 Liens des livrables

- **API déployée (HTTPS)** : `<URL_API_DEPLOYEE>` *(à compléter après déploiement)*
- **APK Release (Android)** : `app/build/outputs/apk/release/app-release.apk` *(à générer avec NDK configuré)*
- **Vidéo de démonstration (≤ 3 min)** : [`docs/demo.mp4`](docs/demo.mp4)
- **Document de conception (M1)** : [`docs/design.pdf`](docs/design.pdf)
- **Rapport final (M4)** : [`docs/report.pdf`](docs/report.pdf)
- **Tableau de suivi (Issue Board)** : `<LIEN_ISSUE_BOARD>` *(à compléter)*

---

## 🧱 Architecture technique

- **Backend (`api/`)** : Node.js 24+, Express 5, TypeScript, Mongoose (MongoDB Atlas), Zod, Argon2id/bcrypt, JWT (access token court + refresh token rotatif haché), Helmet, Rate Limiting.
- **Frontend (`app/`)** : Flutter (stable), Clean Architecture **feature-first** (`domain`, `data`, `presentation`), `flutter_bloc` (BLoC / Cubit), `get_it` (composition root unique), `go_router` (navigation déclarative + garde d'authentification), `dio` (intercepteur avec refresh concurrent-safe), `flutter_secure_storage`.
- **Fonctionnalités métier** :
  - `auth` : inscription, connexion, rafraîchissement des jetons, déconnexion
  - `courses` : création/gestion de cours (enseignant), adhésion par code unique (étudiant)
  - `quizzes` : création de quiz chronométrés et QCM (réponses exactes protégées côté serveur)
  - `attempts` : passage de quiz, soumission, correction automatique côté serveur, unicité de tentative
  - `leaderboard` : résultats par question/étudiant et classement calculé par le serveur

---

## 🚀 Lancer le projet en local (moins de 10 minutes)

### Prérequis
- **Node.js** ≥ 24 et **npm**
- **MongoDB** (local ou URI MongoDB Atlas)
- **Flutter SDK** (canal stable) et un appareil Android / émulateur

### 1. Cloner le dépôt
```bash
git clone https://github.com/Kevin23phx/QuizeArena.git
cd QuizeArena
```

### 2. Lancer l'API (`api/`)
```bash
cd api
cp .env.example .env   # Configurer MONGO_URI, JWT_ACCESS_SECRET, JWT_REFRESH_SECRET
npm install
npm run dev            # Démarre l'API sur http://localhost:3000
```

### 3. Lancer l'application Flutter (`app/`)
```bash
cd ../app
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:3000
```
*(Sur un téléphone physique connecté en USB, remplacer `10.0.2.2` par l'adresse IP locale de votre machine ou l'URL HTTPS déployée.)*

### 4. Vérifications et tests
```bash
# Tests API
cd api && npm test

# Analyse et tests Flutter
cd app && flutter analyze && flutter test
```

---

## 📡 Table des endpoints API (aperçu)

| Méthode | Chemin | Rôle requis | Code succès | Erreurs principales | Description |
|---|---|---|---|---|---|
| `POST` | `/auth/register` | Public | `201` | `400`, `409`, `422` | Inscription d'un utilisateur (`student` / `teacher`) |
| `POST` | `/auth/login` | Public | `200` | `400`, `401`, `429` | Connexion et émission des jetons |
| `POST` | `/auth/refresh` | Public (refresh token) | `200` | `401` | Rotation du refresh token et nouvel access token |
| `POST` | `/auth/logout` | Authentifié | `204` | `401` | Révocation de la session |
| `GET` | `/courses` | Authentifié | `200` | `401` | Liste paginée des cours de l'utilisateur |
| `POST` | `/courses` | `teacher` | `201` | `401`, `403`, `422` | Création d'un cours avec `joinCode` unique |
| `POST` | `/courses/join` | `student` | `200` | `400`, `404`, `409` | Rejoindre un cours via son code |
| `GET` | `/courses/:id/quizzes` | Membre / Propriétaire | `200` | `401`, `403`, `404` | Liste des quiz d'un cours |
| `POST` | `/courses/:id/quizzes` | `teacher` (propriétaire) | `201` | `401`, `403`, `422` | Créer un quiz et ses questions |
| `POST` | `/quizzes/:id/attempts` | `student` (membre) | `201` | `403`, `409` | Démarrer une tentative (horodatage serveur) |
| `POST` | `/attempts/:id/submit` | `student` (propriétaire) | `200` | `400`, `403`, `409` | Soumettre les réponses et calculer la note |
| `GET` | `/quizzes/:id/leaderboard` | Membre / Propriétaire | `200` | `401`, `403`, `404` | Classement du quiz calculé par le serveur |

*(Documentation complète disponible dans `docs/design.pdf` et la collection API associée.)*

---

## 🧪 Comptes de test

| Rôle | Email | Mot de passe | Usage |
|---|---|---|---|
| **Enseignant** | `teacher@quizarena.test` | `Teacher123!` | Création de cours, quiz, questions et suivi des résultats |
| **Étudiant 1** | `student1@quizarena.test` | `Student123!` | Adhésion via code, passage de quiz, consultation du classement |
| **Étudiant 2** | `student2@quizarena.test` | `Student123!` | Tests d'autorisation (isolation des tentatives) et classement |

---

## ⚠️ Limites connues et reste à finaliser

- Les fichiers `docs/design.pdf`, `docs/report.pdf` et `docs/demo.mp4` contiennent actuellement des versions préliminaires à compléter/remplacer par les documents finaux de la soutenance.
- L'APK release (`flutter build apk --release`) nécessite l'installation du NDK Android (`28.2.13676358`) sur la machine de build.
- Les endpoints exacts du dossier `api/` sont en cours d'intégration entre les branches de l'équipe (`feat/quizzes-integration`, `feature/attempts-flutter`, `feat/flutter-auth`).
