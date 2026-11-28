# QuizeArena Project

## Pitch
A Flutter app (with BLoC) and a Node.js/Express/MongoDB API for creating and taking class quizzes.

## Team members & roles
- Alice – Team lead / API lead
- Bob – App lead / Quality lead
- Carol – Product / UX lead

## Links (to be replaced before submission)
- **Deployed API**: <API_URL>
- **Release APK**: `app/build/outputs/apk/release/app-release.apk`
- **Demo video**: `docs/demo.mp4`

## How to run locally (≤ 10 min)
1. Clone the repo.
2. `cd api && npm install && npm run dev` (API on http://localhost:3000).
3. `cd ../app && flutter pub get && flutter run` (connect a device).

## Endpoint table (placeholder)
| Method | Path | Role | Success | Errors |
|--------|------|------|---------|--------|
| POST   | /auth/register | Guest | 201 | 400, 409 |
| POST   | /auth/login    | Guest | 200 | 400, 401 |
| GET    | /quizzes       | User  | 200 | 401 |
| ...    | ...            | ...   | ... | ... |

## Test accounts (placeholder)
- admin@example.com / password123
- teacher@example.com / password123
- student@example.com / password123

## Known limitations (placeholder)
- Push notifications not implemented.
- Offline write queue not implemented.
- Real‑time quiz mode pending.
