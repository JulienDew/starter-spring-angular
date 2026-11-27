# Starter Spring Boot + Angular

Génère un projet complet en une commande :

- **Back** : API REST Spring Boot (Maven, PostgreSQL, Flyway, Security, Mail…) via start.spring.io
- **Front** : Angular via `ng new`, servi par Nginx en production
- **Docker Compose** : front, API, PostgreSQL 18, Mailpit
- **mise** : versions de Java, Node et Angular CLI au même endroit

## Prérequis

[mise](https://mise.jdx.dev/), `curl`, `unzip`, `openssl`, `git`, et Docker pour lancer la stack.
Pas besoin d'installer Java, Node ou Angular CLI : mise s'en charge.

Systèmes : **Linux** et **macOS**. Sous **Windows**, passer par **WSL2** (avec Docker Desktop, intégration WSL activée)
et cloner dans le système de fichiers de WSL (`~/…`, pas `/mnt/c/…`) : `init.sh` est un script bash.

## Créer un projet

```bash
git clone <url-du-starter> mon-projet
cd mon-projet
$EDITOR starter.conf     # au minimum PROJECT_NAME
./init.sh
```

Le script installe les outils, génère `mon-projet-back/` et `mon-projet-front/`, copie les modèles,
crée `.env` avec un mot de passe aléatoire, puis **supprime les fichiers du starter et repart d'un dépôt
Git neuf**. Le dossier devient le projet : le starter ne s'y met plus à jour (ce qui évite les conflits).

## Où modifier quoi

| Fichier | Contenu |
|---|---|
| `starter.conf` | Choix du projet : nom, groupId, ports, options de `ng new`, dépendances Spring |
| `mise.toml` | Versions des outils (Java, Node, Angular CLI) + tâche `sync-versions` |
| `templates/root/` | `compose.yaml`, `README.md`, `.env.example`, `.gitignore`, `.gitattributes` du projet |
| `templates/back/` | `application.yaml`, `V1__init.sql`, `Dockerfile`, `.dockerignore`, `java/` (code de départ, copié dans le package du projet) |
| `templates/front/` | `Dockerfile`, `nginx.conf`, `proxy.conf.json`, `.dockerignore` |

Marqueurs remplacés dans les modèles : `__PROJECT_NAME__`, `__PROJECT_DESCRIPTION__`, `__GROUP_ID__`, `__PACKAGE__`,
`__DB_NAME__`, `__API_PORT__`, `__NG_PORT__`, `__WEB_PORT__`, `__DB_PORT__`, `__MAIL_UI_PORT__`, `__SMTP_PORT__`. Les lignes `ARG JAVA_VERSION` / `ARG NODE_VERSION` des
Dockerfiles sont remplies par `mise run sync-versions` à partir de `mise.toml`.

## Mettre à jour le starter

Modifier les modèles ou les versions ici, commiter, pousser : les **prochains** projets en profitent.
Les projets déjà générés ne changent pas.
