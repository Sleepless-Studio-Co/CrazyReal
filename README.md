# CrazyReal

Application mobile de réseau social autour de **défis photo** : répondre au challenge du moment, consulter le fil de publications, gérer ses amis et échanger en messagerie instantanée.

Projet **EIP** (Epitech) — monorepo **Flutter** (client) + **NestJS** (API).

---

## Table des matières

- [Fonctionnalités](#fonctionnalités)
- [Stack technique](#stack-technique)
- [Architecture du dépôt](#architecture-du-dépôt)
- [Prérequis](#prérequis)
- [Démarrage rapide](#démarrage-rapide)
- [Configuration](#configuration)
- [Notifications push Firebase](#notifications-push-firebase)
- [Backend (API)](#backend-api)
- [Application mobile](#application-mobile)
- [API REST (aperçu)](#api-rest-aperçu)
- [Messagerie temps réel](#messagerie-temps-réel)
- [Base de données](#base-de-données)
- [Tests et qualité](#tests-et-qualité)
- [CI / CD](#ci--cd)
- [Dépannage](#dépannage)
- [Licence](#licence)

---

## Fonctionnalités

| Domaine | Description |
|--------|-------------|
| **Challenges** | Défis hebdomadaires et spéciaux, actifs sur une fenêtre temporelle définie |
| **Administration** | Page mobile réservée aux admins pour créer, modifier, activer/désactiver et supprimer les défis globaux |
| **Publications** | Prise de photo via la caméra, upload lié au challenge en cours, fil d’actualité |
| **Comptes** | Inscription, connexion JWT (access + refresh), connexion Google (SSO), profil et avatars |
| **Amis** | Demandes, acceptation, liste d’amis |
| **Chat** | Conversations 1-à-1 et groupes, messages via REST + notifications WebSocket |
| **i18n** | Interface mobile FR / EN ; messages API localisés (EN par défaut) |

---

## Stack technique

| Couche | Technologies |
|--------|----------------|
| **Mobile** | Flutter 3.x, Dart 3.5+, `http`, `socket_io_client`, `camera`, `google_sign_in`, `flutter_dotenv` |
| **Backend** | NestJS 11, Prisma 6, PostgreSQL 15, Passport JWT, Socket.io |
| **Outils** | Docker Compose, Swagger, semantic-release (tags) |

---

## Architecture du dépôt

```
CrazyReal/
├── mobile/                 # Application Flutter (Android, iOS, Web, desktop)
│   ├── lib/                # UI, services, l10n
│   └── .env.example        # URL de l'API
├── backend/                # API NestJS
│   ├── src/                # Modules auth, users, friends, chat, posts/challenges
│   ├── prisma/             # Schéma, migrations, seed
│   ├── docker-compose.yml  # Dev : API + PostgreSQL + pgAdmin
│   ├── docker-compose.prod.yml  # Prod : image build, DB non exposée
│   └── .env.example
└── .github/workflows/      # CI (build backend + APK Android)
```

---

## Prérequis

### Backend (Docker — recommandé)

- [Docker](https://docs.docker.com/get-docker/) et Docker Compose v2

### Backend (installation locale)

- [Node.js](https://nodejs.org/) **20.x**
- [PostgreSQL](https://www.postgresql.org/) **15+**

### Mobile

- [Flutter SDK](https://docs.flutter.dev/get-started/install) **stable** (≥ 3.5, CI : 3.41.2)
- Pour Android : JDK 17, Android SDK
- Pour iOS (macOS uniquement) : Xcode

---

## Démarrage rapide

### 1. Cloner le dépôt

```bash
git clone git@github.com:Sleepless-Studio-Co/CrazyReal.git CrazyReal
cd CrazyReal
```

### 2. Lancer le backend

```bash
cd backend
cp .env.example .env
# Éditer .env (JWT_SECRET obligatoire en local hors Docker)
docker compose up --build
```

L’API est disponible sur **http://localhost:3000**.  
Documentation Swagger : **http://localhost:3000/api**

### 3. Lancer l’application mobile

```bash
cd mobile
cp .env.example .env
# Définir API_BASE_URL=http://<IP-machine>:3000
# Sur émulateur Android : souvent http://10.0.2.2:3000
flutter pub get
flutter run
```

> **Note :** la caméra n’est pas disponible sur toutes les cibles (ex. certaines builds Web). Privilégier un appareil physique ou un émulateur Android/iOS pour la création de posts.

---

## Configuration

### Backend — variables d’environnement

Fichier : `backend/.env` (voir `backend/.env.example`).

| Variable | Description | Exemple |
|----------|-------------|---------|
| `DATABASE_URL` | Connexion PostgreSQL (Prisma) | `postgresql://user:pass@localhost:5432/crazydb` |
| `API_HOST` | Hôte d’écoute | `0.0.0.0` |
| `API_PORT` | Port (informatif ; l’app écoute sur 3000 dans `main.ts`) | `3000` |
| `JWT_SECRET` | Secret de signature JWT | Générer avec `openssl rand -base64 32` |
| `JWT_ACCESS_EXPIRATION` | Durée du token d’accès | `15m` |
| `JWT_REFRESH_EXPIRATION` | Durée du refresh token | `30d` |
| `FIREBASE_SERVICE_ACCOUNT` | JSON du compte de service Firebase Admin |
| `BOOTSTRAP_ADMIN` | Créer un compte admin au démarrage | `true` / absent |
| `BOOTSTRAP_ADMIN_EMAIL` | Email admin (si bootstrap actif) | `admin@example.com` |
| `BOOTSTRAP_ADMIN_PASSWORD` | Mot de passe admin | *(à définir)* |
| `BOOTSTRAP_ADMIN_USERNAME` | Pseudo admin | `admin` |
| `GOOGLE_CLIENT_ID` | Audiences acceptées pour les ID tokens Google (séparées par des virgules) | `xxxx.apps.googleusercontent.com` |

Avec **Docker Compose**, `DATABASE_URL` est déjà injectée :

`postgresql://crazyuser:crazypassword@db:5432/crazydb?schema=public`

**pgAdmin** (optionnel, local uniquement) : http://localhost:5050 — `admin@crazyreal.com` / `admin`.
Pour l’exposer sur la machine hôte, copier `docker-compose.override.example.yml`
en `docker-compose.override.yml` : le port est alors lié à `127.0.0.1` et reste
inaccessible depuis le réseau.

Les identifiants PostgreSQL peuvent être surchargés avec `POSTGRES_USER`,
`POSTGRES_PASSWORD` et `POSTGRES_DB` (valeurs de développement par défaut :
`crazyuser` / `crazypassword` / `crazydb`). En production, ils sont obligatoires
et proviennent de `.env.production`.

### Mobile — variables d’environnement

Fichier : `mobile/.env` (voir `mobile/.env.example`).

| Variable | Description |
|----------|-------------|
| `API_BASE_URL` | URL de base de l’API (sans slash final) |
| `GOOGLE_SERVER_CLIENT_ID` | ID client OAuth **Web** (obligatoire sur Android) |
| `GOOGLE_CLIENT_ID` | ID client OAuth **iOS** (optionnel si défini dans `Info.plist`) |

Exemples :

```env
# Machine locale
API_BASE_URL=http://localhost:3000

# Émulateur Android → hôte de la machine
API_BASE_URL=http://10.0.2.2:3000

# Appareil physique (même réseau Wi‑Fi)
API_BASE_URL=http://192.168.1.42:3000
```

## Notifications push Firebase

Les notifications FCM nécessitent une configuration côté mobile et côté API.
Le fichier `mobile/.env` contient uniquement l’URL de l’API : il ne suffit pas
à configurer Firebase.

### Configuration mobile

Les fichiers suivants doivent être présents pour utiliser FCM sur Android :

- `mobile/lib/firebase_options.dart`
- `mobile/android/app/google-services.json`

Chaque collaborateur doit avoir accès au projet Firebase `crazyreal`, puis
exécuter depuis le dossier `mobile/` :

```bash
dart pub global activate flutterfire_cli
npm install --global --prefix "$HOME/.local" firebase-tools
export PATH="$PATH:$HOME/.pub-cache/bin:$HOME/.local/bin"
firebase login
flutterfire configure --project=crazyreal
flutter clean
flutter pub get
```

Si le projet Firebase n’est pas visible, il faut être ajouté au projet avec un
rôle Firebase/Google Cloud suffisant. Les fichiers générés doivent correspondre
au projet `crazyreal` et à l’application Android `com.example.mobile`.

### Configuration backend

Le backend utilise Firebase Admin pour envoyer les push. Un responsable du
projet doit générer une clé dans **Firebase Console > Project settings >
Service accounts > Generate new private key**, puis la transmettre via un
canal sécurisé. Ne jamais committer cette clé.

Dans `backend/.env`, ajouter le JSON complet sur une seule ligne :

```env
FIREBASE_SERVICE_ACCOUNT='{"type":"service_account","project_id":"crazyreal",...}'
```

Le fichier `backend/docker-compose.yml` charge automatiquement `backend/.env`.
Après avoir modifié ce fichier, recréer le conteneur API :

```bash
cd backend
docker compose up --build --force-recreate -d
docker compose logs -f api
```

Le log ne doit pas contenir `FIREBASE_SERVICE_ACCOUNT is not configured`.

### Vérification après installation

```bash
# Terminal 1
cd backend
docker compose up --build

# Terminal 2
cd mobile
flutter run
```

Reconnecter l’utilisateur dans l’application après l’installation : son token
FCM est alors enregistré automatiquement par l’API.

### Connexion avec Google (SSO)

Le bouton **« Se connecter avec Google »** de l’écran de connexion utilise le flux natif Google (`google_sign_in`) puis échange l’ID token auprès de l’API (`POST /auth/google`). Côté serveur, le token est vérifié avec `google-auth-library`, puis le compte est créé ou rattaché par email.

Configuration (Google Cloud Console → *APIs & Services* → *Credentials*) :

1. Créer un **ID client OAuth** de type **Web** → le renseigner dans `backend/.env` (`GOOGLE_CLIENT_ID`) **et** dans `mobile/.env` (`GOOGLE_SERVER_CLIENT_ID`). C’est l’audience du token et l’élément requis sur Android.
2. Créer un **ID client OAuth** de type **iOS** → le renseigner dans `mobile/.env` (`GOOGLE_CLIENT_ID`) ou dans `ios/Runner/Info.plist`, et remplacer le champ `GIDClientID` ainsi que le scheme `CFBundleURLSchemes` (`com.googleusercontent.apps.<CLIENT_ID>` inversé).
3. Sur **Android**, enregistrer le package de l’application (`applicationId`, par défaut `com.example.mobile`) et l’empreinte **SHA‑1** de la clé de signature (celle du debug pour le développement) dans la console Google.
4. Plusieurs audiences peuvent être acceptées côté API : séparer les IDs par des virgules dans `GOOGLE_CLIENT_ID`.

Les comptes Google disposent d’un `password` nul en base et leur email est marqué comme vérifié.

---

## Backend (API)

### Docker Compose (recommandé)

```bash
cd backend
docker compose up --build
```

Services :

| Service | Accès | Rôle |
|---------|-------|------|
| `api` | `http://localhost:3000` | API NestJS (hot reload via volume) |
| `db` | réseau Docker interne (`db:5432`), `127.0.0.1:5432` en local | PostgreSQL |
| `pgadmin` | `http://localhost:5050` (local uniquement) | Interface d’administration BDD |

`db` et `pgadmin` ne sont **pas exposés publiquement**. Pour y accéder depuis
la machine hôte, copier `docker-compose.override.example.yml` en
`docker-compose.override.yml` : les ports sont alors liés à `127.0.0.1` et
restent inaccessibles depuis le réseau. L’API applique les migrations
versionnées (`prisma migrate deploy`) à chaque démarrage.

Arrêt et suppression des volumes (réinitialise la BDD) :

```bash
docker compose down -v
```

### Déploiement production (Docker)

L’image de production est un build multi-stage sans devDependencies, lancée
avec `node dist/main` (aucun hot reload) sous un utilisateur non-root. Les
migrations sont appliquées au démarrage par `docker-entrypoint.sh`.

```bash
cd backend
cp .env.production.example .env.production   # renseigner les secrets
docker compose --env-file .env.production -f docker-compose.prod.yml up -d --build
```

Points clés :

- Aucun volume de code source n’est monté : l’image est immuable.
- `db` n’a **aucun port publié** et `pgadmin` n’est pas démarré.
- L’API n’écoute que sur `127.0.0.1:3000` : placer un reverse proxy TLS devant.
- Les médias uploadés sont conservés dans le volume `uploads_data`.
- Ne jamais committer `.env.production`.

### Installation locale (sans Docker)

```bash
cd backend
cp .env.example .env
npm ci
npx prisma migrate deploy
npm run db:seed          # optionnel : challenges de la semaine
npm run start:dev
```

### Commandes utiles

```bash
npm run build            # Compilation TypeScript
npm run start:prod       # Production (dist/)
npm run lint             # ESLint
npm run test             # Tests unitaires Jest
npm run test:e2e         # Tests e2e
```

Les fichiers uploadés (photos de posts) sont servis sous `/uploads/`.

---

## Application mobile

```bash
cd mobile
flutter pub get
flutter gen-l10n          # si les traductions ne sont pas générées
flutter run               # choisir un device : flutter devices
```

Build release Android :

```bash
flutter build apk --release
```

L’APK se trouve dans `mobile/build/app/outputs/flutter-apk/app-release.apk`.

### Navigation principale

| Onglet | Écran |
|--------|--------|
| Accueil | Fil des publications |
| Amis | Demandes et liste d’amis |
| Nouveau | Caméra + envoi pour le challenge actif |
| Paramètres | Préférences |
| Compte | Profil, avatar, déconnexion |

---

## API REST (aperçu)

Authentification : en-tête `Authorization: Bearer <access_token>` pour les routes protégées.

Documentation interactive : **GET** `/api` (Swagger).

### Authentification — `/auth`

| Méthode | Route | Auth | Description |
|---------|-------|------|-------------|
| `POST` | `/auth/register` | Non | Inscription (`email`, `password`, `username`) |
| `POST` | `/auth/login` | Non | Connexion |
| `POST` | `/auth/google` | Non | Connexion / inscription via Google (`idToken`) |
| `POST` | `/auth/refresh` | Non | Renouvellement du token |
| `POST` | `/auth/logout` | Oui | Révocation du refresh token |
| `GET` | `/auth/me` | Oui | Profil courant |
| `PATCH` | `/auth/me` | Oui | Mise à jour email / username |

### Challenges & posts

| Méthode | Route | Auth | Description |
|---------|-------|------|-------------|
| `GET` | `/challenge/current` | Oui | Challenge actif |
| `POST` | `/posts` | Oui | Upload photo (`multipart/form-data`, champ `file`) |
| `GET` | `/posts` | Oui | Liste des posts (avec utilisateur) |
| `GET` | `/posts/top` | Oui | Meilleurs posts (les plus upvotés) des défis globaux terminés ; `period` = `week`, `month` ou `all` (défaut). Même visibilité que le feed, top 50 |

### Amis — `/friends`

| Méthode | Route | Description |
|---------|-------|-------------|
| `POST` | `/friends/request/:username` | Envoyer une demande |
| `PATCH` | `/friends/accept/:requestId` | Accepter une demande |
| `GET` | `/friends` | Liste des amis |
| `GET` | `/friends/requests` | Demandes en attente |

### Chat — `/chat`

Chaque participant d'un groupe a un rôle : `ADMIN` (peut retirer un membre, promouvoir/rétrograder un autre admin) ou `MEMBER`. Le créateur du groupe devient automatiquement `ADMIN`. Un groupe garde toujours au moins un admin (promotion automatique du membre le plus ancien si le dernier admin quitte le groupe).

| Méthode | Route | Description |
|---------|-------|-------------|
| `GET` | `/chat` | Conversations de l’utilisateur |
| `POST` | `/chat/group` | Créer un groupe (`name`, `members[]` doivent être des amis acceptés) |
| `GET` | `/chat/:id/members` | Liste des membres et de leur rôle |
| `DELETE` | `/chat/:id/leave` | Quitter un groupe |
| `DELETE` | `/chat/:id/members/:memberId` | Retirer un membre (admin uniquement) |
| `PATCH` | `/chat/:id/members/:memberId/promote` | Promouvoir un membre en admin (admin uniquement) |
| `PATCH` | `/chat/:id/members/:memberId/demote` | Rétrograder un admin en membre (admin uniquement) |
| `POST` | `/chat/:id/messages` | Envoyer un message |
| `GET` | `/chat/:id/messages` | Historique des messages (paginé : `limit`, `cursor`) |

### Utilisateurs — `/users`

Routes protégées pour le profil et la gestion des avatars (sélection prédéfinie ou upload).

### Administration — `/admin`

Réservé aux comptes `role = ADMIN` (`JwtAuthGuard` + `AdminGuard`). Ces routes ne portent que
sur les **défis globaux** ; les défis de groupe restent gérés par leur conversation.
Elles alimentent la page Administration de l'app mobile (Réglages → Administration,
visible uniquement pour un admin).

| Méthode | Route | Description |
|---------|-------|-------------|
| `GET` | `/admin/challenges` | Lister les défis globaux (avec le nombre de posts liés) |
| `POST` | `/admin/challenges` | Créer un défi (`title`, `description?`, `date?`, `type?`, `isActive?`) |
| `PATCH` | `/admin/challenges/:id` | Modifier un défi (champs partiels, dont `isActive`) |
| `DELETE` | `/admin/challenges/:id` | Supprimer un défi (refusé s'il contient des posts) |
| `POST` | `/admin/import-challenges` | Importer en masse depuis `prisma/challenges.json` |

> **À savoir** : la contrainte `@@unique([date, type, conversationId])` ne protège **pas** les défis
> globaux des doublons. PostgreSQL considère deux `NULL` comme distincts dans un index unique, et
> `conversationId` vaut `NULL` pour tout défi global — deux défis de même date et même type sont donc
> acceptés. Si leurs fenêtres d'activité se chevauchent, `GET /challenge/current` n'en renvoie qu'un
> seul (tri : `SPECIAL` d'abord, puis date décroissante) et l'autre reste invisible dans l'app.
> L'API renvoie `409 Conflict` uniquement si la contrainte se déclenche réellement.

---

## Messagerie temps réel

Le client se connecte via **Socket.io** sur la même origine que `API_BASE_URL`, en passant le JWT d'accès dans `auth.token` lors du handshake (sinon le `WsJwtAuthGuard` refuse la connexion et aucun événement n'est jamais reçu).

| Événement (client → serveur) | Description |
|------------------------------|-------------|
| `joinRoom` | Rejoindre une conversation (`conversationId`) |
| `typing` | Signale que l'utilisateur est en train d'écrire (`conversationId`) |
| `stopTyping` | Signale l'arrêt de la saisie (`conversationId`) |

| Événement (serveur → client) | Description |
|------------------------------|-------------|
| `newMessage` | Nouveau message dans la room |
| `joinRoomError` | Erreur d’authentification ou d’accès |
| `userTyping` | Un autre participant est en train d'écrire (`userId`, `username`) |
| `userStoppedTyping` | Un autre participant a arrêté d'écrire (`userId`, `username`) |

L’authentification WebSocket utilise le JWT (guard `WsJwtAuthGuard`).

---

## Base de données

Modèle principal (Prisma) :

- **User** — compte, avatars, relations
- **Challenge** / **Post** — défis et publications photo
- **Friendship** — statuts `PENDING`, `ACCEPTED`, `BLOCKED`
- **Conversation** / **Participant** / **Message** — messagerie
- **RefreshToken** — sessions persistantes

Commandes :

```bash
cd backend
npx prisma migrate deploy    # appliquer les migrations versionnées
npx prisma migrate status    # vérifier l’état des migrations
npx prisma studio            # interface graphique
npm run db:seed              # challenges hebdomadaires de démo
```

Les migrations sont **versionnées** (`prisma/migrations/`) et appliquées avec
`prisma migrate deploy` au démarrage des conteneurs (dev et prod). `prisma db
push` n’est plus utilisé.

> **Base existante créée avec `db push`** : `migrate deploy` tenterait de rejouer
> toutes les migrations. Pour éviter cela, marquer les migrations déjà présentes
> comme appliquées avant le premier déploiement :
>
> ```bash
> # Pour chaque migration déjà présente dans la base :
> npx prisma migrate resolve --applied <nom_du_dossier_migration>
> npx prisma migrate status   # doit indiquer "Database schema is up to date"
> ```
>
> En développement, le plus simple reste de réinitialiser le volume :
> `docker compose down -v` (destructif).

Types de challenge : `WEEKLY_A`, `WEEKLY_B`, `SPECIAL` (durées actives : 84 h / 84 h / 24 h).

---

## Tests et qualité

### Backend

```bash
cd backend
npm run test
npm run test:e2e
npm run lint
```

### Mobile

```bash
cd mobile
flutter analyze
flutter test
```

---

## CI / CD

Workflow GitHub Actions : `.github/workflows/ci.yml`

| Job | Déclencheur | Action |
|-----|-------------|--------|
| **Test Backend** | Modifications dans `backend/` | `npm ci` + `npm run test` |
| **Test Mobile** | Modifications dans `mobile/` | `flutter analyze` + `flutter test` |
| **Build Backend** | Modifications dans `backend/` | `npm ci` + `npm run build` |
| **Build Mobile (Android)** | Modifications dans `mobile/` | APK release en artifact |
| **Semantic Release** | Push sur `main` | Versioning automatique |
| **Upload Release Assets** | Tags `v*.*.*` | APK attaché à la release GitHub |

Les changements uniquement sur des fichiers `.md` ne déclenchent pas la CI (`paths-ignore`).

---

## Dépannage

| Problème | Piste de résolution |
|----------|-------------------|
| L’app mobile ne joint pas l’API | Vérifier `API_BASE_URL`, pare-feu, même réseau ; sur Android utiliser `10.0.2.2` pour localhost |
| `401 Unauthorized` | Token expiré — se reconnecter ; vérifier `JWT_SECRET` identique entre redémarrages |
| Aucun challenge actif | Lancer `npm run db:seed` ou créer un challenge actif en BDD |
| Erreur Prisma au démarrage Docker | Attendre que PostgreSQL soit prêt ; vérifier `npx prisma migrate status`. Ne pas utiliser `db push` : si la base existait avant les migrations, faire un *baseline* (`migrate resolve --applied`), ou réinitialiser le volume en dev (`docker compose down -v`, destructif) |
| Caméra indisponible | Tester sur mobile physique ou émulateur, pas sur Web |

---

## Licence

Projet **privé** — `UNLICENSED` (voir `backend/package.json`).  
Usage, distribution et modification soumis aux règles de votre équipe / établissement EIP.

---

## Équipe & contribution

1. Créer une branche depuis `main`
2. Commiter avec des messages clairs (Conventional Commits recommandé pour semantic-release)
3. Ouvrir une pull request — la CI valide les parties modifiées (backend et/ou mobile)

Pour signaler un bug ou proposer une évolution, utiliser les modèles d’issues dans `.github/ISSUE_TEMPLATE/`.
