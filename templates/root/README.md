# __PROJECT_NAME__

__PROJECT_DESCRIPTION__

- **Back** : API REST Java / Spring Boot (`__PROJECT_NAME__-back/`)
- **Front** : Angular (`__PROJECT_NAME__-front/`)
- **Base de données** : PostgreSQL 18
- **Mails en développement** : Mailpit (faux serveur SMTP)

---

## Prérequis

| Outil | Rôle |
|---|---|
| [Docker](https://docs.docker.com/) + Docker Compose | PostgreSQL, Mailpit, et la stack complète |
| [mise](https://mise.jdx.dev/) | Versions de Java, Node et Angular CLI du projet (`mise.toml`) |

Systèmes : Linux, macOS, ou Windows via **WSL2** (projet cloné dans le système de fichiers de WSL, pas sous `/mnt/c/`).

Docker doit tourner (`docker info`). Sous Linux, si besoin, une seule fois : `sudo systemctl enable --now docker`.
Sous macOS et Windows : lancer Docker Desktop (sous Windows, avec l'intégration WSL activée).

---

## Installer le projet (après un clone)

```bash
mise trust && mise install   # Java, Node et Angular CLI aux versions de mise.toml
cp .env.example .env         # puis remplacer POSTGRES_PASSWORD
cd __PROJECT_NAME__-front && npm install && cd ..
docker compose up -d --build
```

| Service                       | Adresse                                       |
| ----------------------------- | --------------------------------------------- |
| Front (Nginx, stack complète) | http://localhost:__WEB_PORT__                 |
| API (via le front)            | http://localhost:__WEB_PORT__/api             |
| Mailpit (mails capturés)      | http://localhost:__MAIL_UI_PORT__             |
| PostgreSQL                    | `localhost:__DB_PORT__` (5432 dans le réseau Docker) |

---

## Développer au quotidien

L'infrastructure tourne dans Docker, le code tourne en local (rechargement rapide).

```bash
docker compose up -d db mailpit                         # 1. base + mails
cd __PROJECT_NAME__-back && ./mvnw spring-boot:run      # 2. API sur http://localhost:__API_PORT__/api (DevTools)
cd __PROJECT_NAME__-front && ng serve                   # 3. front sur http://localhost:__NG_PORT__ (/api relayé vers l'API locale)
```

Vérifier que l'API répond : `curl http://localhost:__API_PORT__/api/health` → `{"status":"UP"}`
(via `ng serve` : http://localhost:__NG_PORT__/api/health, via Docker : http://localhost:__WEB_PORT__/api/health).

Sécurité (`config/SecurityConfig.java`) : `/api/health` est public, tout le reste répond **401**
tant que l'authentification n'est pas branchée. Pas de session, pas de page de login : c'est une API REST.

Le front Docker est publié sur le port __WEB_PORT__ : il peut tourner en même temps que l'API locale (__API_PORT__).

---

## Changer une version (Java, Node, Angular CLI)

1. Modifier `mise.toml`
2. `mise install`
3. `mise run sync-versions` : reporte Java et Node dans les Dockerfiles (Docker ne lit pas `mise.toml`)

La version d'Angular utilisée par le build Docker vient de `package-lock.json` : elle suit le projet automatiquement.

---

## Commandes

### Docker

| Commande | Effet |
|---|---|
| `docker compose up -d --build` | Construit les images et lance toute la stack |
| `docker compose up -d db mailpit` | Lance seulement la base et Mailpit (développement local) |
| `docker compose watch` | Lance la stack et reconstruit l'API à chaque modification du back |
| `docker compose ps` | État des services |
| `docker compose logs -f api` | Suit les logs d'un service (`api`, `web`, `db`, `mailpit`) |
| `docker compose restart api` | Redémarre un service |
| `docker compose down` | Arrête et supprime les conteneurs (les données restent) |
| `docker compose down -v` | ⚠️ Supprime aussi le volume : **toutes les données de la base sont perdues** |
| `docker compose exec db psql -U __DB_NAME__ -d __DB_NAME__` | Ouvre une console SQL dans la base |

### mise

| Commande | Effet |
|---|---|
| `mise install` | Installe toutes les versions déclarées dans `mise.toml` |
| `mise run sync-versions` | Reporte les versions Java et Node dans les Dockerfiles |
| `mise ls` | Versions actives et fichier d'où elles viennent |
| `mise ls-remote java` | Versions disponibles (ex. `mise ls-remote java \| grep temurin`) |
| `mise doctor` | Diagnostic (activation dans le shell, problèmes de configuration) |

### Java / Maven (dans `__PROJECT_NAME__-back/`)

| Commande | Effet |
|---|---|
| `./mvnw spring-boot:run` | Lance l'API (profil `dev`, base sur `localhost:__DB_PORT__`) |
| `./mvnw compile` | Recompile ; DevTools redémarre l'API si elle tourne |
| `./mvnw test` | Lance les tests |
| `./mvnw package -DskipTests` | Produit le JAR dans `target/`, sans les tests |
| `./mvnw dependency:tree` | Arbre des dépendances |

Après une modification du `pom.xml` : arrêter et relancer `./mvnw spring-boot:run`.

### Angular (dans `__PROJECT_NAME__-front/`)

| Commande | Effet |
|---|---|
| `ng serve` | Front sur http://localhost:__NG_PORT__, rechargement automatique, `/api` relayé vers l'API locale |
| `ng build` | Build de production dans `dist/__PROJECT_NAME__-front/browser/` |
| `ng generate component nom` | Crée un composant (`ng g c nom`) |
| `ng generate service nom` | Crée un service (`ng g s nom`) |
| `ng test` | Lance les tests |

---

## Structure

```
__PROJECT_NAME__/
├── compose.yaml              # stack Docker : web, api, db, mailpit
├── .env.example              # modèle des variables d'environnement (.env jamais commité)
├── mise.toml                 # versions de Java, Node, Angular CLI + tâche sync-versions
├── __PROJECT_NAME__-back/    # API Spring Boot
│   ├── Dockerfile
│   └── src/main/resources/
│       ├── application.yaml      # profils dev et docker
│       └── db/migration/         # migrations Flyway (V1__..., V2__...)
└── __PROJECT_NAME__-front/   # application Angular
    ├── Dockerfile, nginx.conf    # image de production (Nginx relaie /api vers l'API)
    └── proxy.conf.json           # ng serve : relaie /api vers l'API locale
```
