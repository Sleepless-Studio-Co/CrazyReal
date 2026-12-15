<p align="center">
  <a href="http://nestjs.com/" target="blank"><img src="https://nestjs.com/img/logo-small.svg" width="120" alt="Nest Logo" /></a>
</p>

[circleci-image]: https://img.shields.io/circleci/build/github/nestjs/nest/master?token=abc123def456
[circleci-url]: https://circleci.com/gh/nestjs/nest

  <p align="center">A progressive <a href="http://nodejs.org" target="_blank">Node.js</a> framework for building efficient and scalable server-side applications.</p>
    <p align="center">
<a href="https://www.npmjs.com/~nestjscore" target="_blank"><img src="https://img.shields.io/npm/v/@nestjs/core.svg" alt="NPM Version" /></a>
<a href="https://www.npmjs.com/~nestjscore" target="_blank"><img src="https://img.shields.io/npm/l/@nestjs/core.svg" alt="Package License" /></a>
<a href="https://www.npmjs.com/~nestjscore" target="_blank"><img src="https://img.shields.io/npm/dm/@nestjs/common.svg" alt="NPM Downloads" /></a>
<a href="https://circleci.com/gh/nestjs/nest" target="_blank"><img src="https://img.shields.io/circleci/build/github/nestjs/nest/master" alt="CircleCI" /></a>
<a href="https://discord.gg/G7Qnnhy" target="_blank"><img src="https://img.shields.io/badge/discord-online-brightgreen.svg" alt="Discord"/></a>
<a href="https://opencollective.com/nest#backer" target="_blank"><img src="https://opencollective.com/nest/backers/badge.svg" alt="Backers on Open Collective" /></a>
<a href="https://opencollective.com/nest#sponsor" target="_blank"><img src="https://opencollective.com/nest/sponsors/badge.svg" alt="Sponsors on Open Collective" /></a>
  <a href="https://paypal.me/kamilmysliwiec" target="_blank"><img src="https://img.shields.io/badge/Donate-PayPal-ff3f59.svg" alt="Donate us"/></a>
    <a href="https://opencollective.com/nest#sponsor"  target="_blank"><img src="https://img.shields.io/badge/Support%20us-Open%20Collective-41B883.svg" alt="Support us"></a>
  <a href="https://twitter.com/nestframework" target="_blank"><img src="https://img.shields.io/twitter/follow/nestframework.svg?style=social&label=Follow" alt="Follow us on Twitter"></a>
</p>
  <!--[![Backers on Open Collective](https://opencollective.com/nest/backers/badge.svg)](https://opencollective.com/nest#backer)
  [![Sponsors on Open Collective](https://opencollective.com/nest/sponsors/badge.svg)](https://opencollective.com/nest#sponsor)-->

## Description

[Nest](https://github.com/nestjs/nest) framework TypeScript starter repository.

## Project setup

```bash
$ npm install
```

## Compile and run the project

```bash
# development
$ npm run start

# watch mode
$ npm run start:dev

# production mode
$ npm run start:prod
```

## Admin bootstrap (secure)

No default admin credentials are hardcoded in source code.

To create an admin user automatically on startup, you must explicitly opt in with environment variables:

```bash
export BOOTSTRAP_ADMIN=true
export BOOTSTRAP_ADMIN_EMAIL='admin@example.com'
export BOOTSTRAP_ADMIN_PASSWORD='change-this-now'
export BOOTSTRAP_ADMIN_USERNAME='admin'
```

Important:

- Never commit real credentials to version control.
- Use this bootstrap only for initial setup.
- Disable it after first successful creation (`BOOTSTRAP_ADMIN=false` or unset it).

## Run tests

```bash
# unit tests
$ npm run test

# e2e tests
$ npm run test:e2e

# test coverage
$ npm run test:cov
```

## Mise en production

Le `docker-compose.yml` sert au développement. Sur le serveur, on utilise `docker-compose.prod.yml` : l'API tourne en mode production (image `Dockerfile.prod`, utilisateur `node`), la base et l'API ne sont pas publiées, et Caddy sert l'API en HTTPS avec un certificat Let's Encrypt.

### Variables à mettre dans `backend/.env`

| Variable | Valeur |
| --- | --- |
| `NODE_ENV` | `production` (coupe Swagger, sauf si `SWAGGER_ENABLED=true`) |
| `JWT_SECRET` | `openssl rand -base64 32`, jamais la valeur de `.env.example`. La changer déconnecte tout le monde. |
| `POSTGRES_PASSWORD` | mot de passe de la base |
| `API_DOMAIN` | domaine de l'API, ex. `api.crazyreal.fr` (le DNS doit pointer sur le serveur) |
| `MAIL_FROM` | adresse d'un domaine vérifié dans Resend. Avec `onboarding@resend.dev`, seuls les mails vers le compte Resend partent. |
| `CORS_ORIGINS` | origines web autorisées (site admin), séparées par des virgules |

`TRUST_PROXY=1` et `UPLOADS_DIR` sont déjà réglés par le compose de prod.

Si la base existe déjà, changer `POSTGRES_PASSWORD` ne suffit pas (Postgres ne lit cette variable qu'à la création du volume) :

```bash
docker compose exec db psql -U crazyuser crazydb -c "ALTER USER crazyuser WITH PASSWORD 'nouveau-mot-de-passe';"
```

### Passer de `db push` aux migrations (une seule fois)

La base de prod a été créée par `prisma db push`, donc Prisma ne sait pas quelles migrations y sont déjà. Avant le premier démarrage avec `docker-compose.prod.yml` :

```bash
# 1. Sauvegarde
docker compose exec db pg_dump -U crazyuser crazydb > backup-$(date +%F).sql

# 2. Écart entre la base et le schéma du repo
DATABASE_URL=postgresql://crazyuser:<mdp>@localhost:5432/crazydb \
  npx prisma migrate diff --from-url "$DATABASE_URL" --to-schema-datamodel prisma/schema.prisma --script
```

Si le diff ne contient que les changements de `20261215120000_audit_followup` (colonnes `lastMessageAt`, `revokedAt` et des index), marquer toutes les autres migrations comme appliquées :

```bash
for m in $(ls prisma/migrations | grep -v -e migration_lock -e 20261215120000_audit_followup); do
  npx prisma migrate resolve --applied "$m"
done
```

Si le diff est vide (la base a déjà reçu ces changements via `db push`), marquer aussi `20261215120000_audit_followup`. Dans tous les autres cas, s'arrêter et regarder le diff avant d'aller plus loin. Ensuite, `prisma migrate deploy` (lancé au démarrage du conteneur) applique les migrations suivantes.

### Démarrer

```bash
docker compose -f docker-compose.prod.yml up -d --build
nc -zv <ip-du-serveur> 5432   # doit échouer : la base n'est pas joignable depuis Internet
```

Pensez à une sauvegarde quotidienne copiée hors du serveur (`pg_dump` en cron) et à sauvegarder aussi le volume `uploads`.

### Tests e2e sur une vraie base

`test/security.e2e-spec.ts` rejoue les scénarios de l'audit (fuites de posts privés, sockets, partage, tokens...). Il vide la base : utilisez une base jetable dont le nom finit par `_e2e` ou `_test`.

```bash
docker run --rm -d --name crazyreal-e2e -e POSTGRES_USER=u -e POSTGRES_PASSWORD=p -e POSTGRES_DB=crazyreal_e2e -p 55432:5432 postgres:15-alpine
DATABASE_URL=postgresql://u:p@localhost:55432/crazyreal_e2e npx prisma migrate deploy
E2E_DATABASE_URL=postgresql://u:p@localhost:55432/crazyreal_e2e npm run test:e2e
```

## Resources

Check out a few resources that may come in handy when working with NestJS:

- Visit the [NestJS Documentation](https://docs.nestjs.com) to learn more about the framework.
- For questions and support, please visit our [Discord channel](https://discord.gg/G7Qnnhy).
- To dive deeper and get more hands-on experience, check out our official video [courses](https://courses.nestjs.com/).
- Deploy your application to AWS with the help of [NestJS Mau](https://mau.nestjs.com) in just a few clicks.
- Visualize your application graph and interact with the NestJS application in real-time using [NestJS Devtools](https://devtools.nestjs.com).
- Need help with your project (part-time to full-time)? Check out our official [enterprise support](https://enterprise.nestjs.com).
- To stay in the loop and get updates, follow us on [X](https://x.com/nestframework) and [LinkedIn](https://linkedin.com/company/nestjs).
- Looking for a job, or have a job to offer? Check out our official [Jobs board](https://jobs.nestjs.com).

## Support

Nest is an MIT-licensed open source project. It can grow thanks to the sponsors and support by the amazing backers. If you'd like to join them, please [read more here](https://docs.nestjs.com/support).

## Stay in touch

- Author - [Kamil Myśliwiec](https://twitter.com/kammysliwiec)
- Website - [https://nestjs.com](https://nestjs.com/)
- Twitter - [@nestframework](https://twitter.com/nestframework)

## License

Nest is [MIT licensed](https://github.com/nestjs/nest/blob/master/LICENSE).
