# Contrat Compte, demande enseignant et espace Admin — PROPOSITION (à valider)

Mêmes conventions que les autres contrats : préfixe `/api/v1`, enveloppe `{data}` / `{data, meta}`,
erreurs `{error:{code,message,details:[{field,message}]}}`.

## Règles métier
- `POST /auth/register` crée TOUJOURS un compte `student`. Aucun champ `role` accepté à l'inscription.
- Un étudiant peut demander le statut enseignant ; **un administrateur décide** (accepter / refuser).
- Un administrateur peut aussi changer directement le rôle d'un compte (student <-> teacher).
- Les comptes `admin` sont créés par seed uniquement : jamais par l'API, jamais attribuables, jamais modifiables.
- **Le rôle est lu en base à chaque requête** (pas copié dans le jeton côté client). Un changement de rôle
  est donc effectif immédiatement ; l'app se réaligne en relisant `GET /me`.
- Toutes les routes `/admin/*` : 403 si l'appelant n'est pas `admin`.

## Compte courant (tout rôle)
- `GET /me` → `{data:{id,name,email,role,roleRequest:{id,status,createdAt}|null}}`
  (`status` ∈ `pending|approved|rejected` ; `roleRequest` = la dernière demande)
- `POST /me/role-request` (étudiant) → 201 `{data:{id,status:"pending",createdAt}}`
  - 409 si une demande est déjà `pending` ou si le compte n'est pas un étudiant.
  - Après un refus, une nouvelle demande est permise.

## Espace administrateur
| Méthode | Chemin | Corps / Params | Succès | Erreurs |
|---|---|---|---|---|
| GET | `/admin/role-requests` | `?status=pending&page&limit` | 200 liste `{id,userId,userName,email,status,createdAt}` | 403 |
| POST | `/admin/role-requests/{id}/decision` | `{decision:"approve"\|"reject"}` | 200/204 | 403, 404, **409 déjà traitée** |
| GET | `/admin/users` | `?page&limit&q` (q = nom ou e-mail) | 200 liste `{id,name,email,role}` | 403 |
| PATCH | `/admin/users/{id}/role` | `{role:"student"\|"teacher"}` | 200 `{data:user}` | 403 (cible admin), 404, 422 (`admin` interdit) |

`approve` : le compte passe `teacher` et la demande `approved` (une seule transaction).

## Sécurité à tester côté API
- étudiant et enseignant reçoivent 403 sur `/admin/*` ;
- `register` avec `role: "teacher"` ou `"admin"` est ignoré/refusé ;
- impossible d'attribuer `admin` ou de modifier un admin ;
- double décision = 409, pas de double effet.
