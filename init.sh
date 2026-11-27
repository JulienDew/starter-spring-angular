#!/usr/bin/env bash
# =============================================================================
# init.sh — transforme ce starter en projet Spring Boot + Angular prêt à lancer.
#
# Usage :
#   git clone <url-du-starter> mon-projet && cd mon-projet
#   (modifier starter.conf, au minimum PROJECT_NAME)
#   ./init.sh          # -y pour ne pas demander de confirmation
#
# Étapes :
#   1. installe les outils de mise.toml (Java, Node, Angular CLI)
#   2. génère <nom>-back via start.spring.io et y copie templates/back
#   3. génère <nom>-front via ng new et y copie templates/front
#   4. génère compose.yaml, README.md, .env.example et .env (mot de passe aléatoire)
#   5. reporte les versions de mise.toml dans les Dockerfiles (mise run sync-versions)
#   6. repart d'un dépôt Git neuf et supprime les fichiers du starter
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")"

YES=false
[[ "${1:-}" == "-y" ]] && YES=true

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m/!\\ %s\033[0m\n' "$*" >&2; }
die()  { printf '\033[1;31mErreur : %s\033[0m\n' "$*" >&2; exit 1; }
trap 'printf "\033[1;31mÉchec (ligne %s) : le dossier est peut-être à moitié généré.\033[0m\n" "$LINENO" >&2' ERR

# --- Configuration -----------------------------------------------------------
[[ -d templates && -f starter.conf ]] || die "templates/ ou starter.conf introuvable : projet déjà initialisé ?"
# shellcheck source=starter.conf
source ./starter.conf

[[ "$PROJECT_NAME" =~ ^[a-z][a-z0-9-]*[a-z0-9]$ ]] \
  || die "PROJECT_NAME='$PROJECT_NAME' : minuscules, chiffres et tirets, commence par une lettre."
[[ "$GROUP_ID" =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)*$ ]] \
  || die "GROUP_ID='$GROUP_ID' invalide (ex. jdw ou com.exemple)."

BACK="$PROJECT_NAME-back"
FRONT="$PROJECT_NAME-front"
PACKAGE="$GROUP_ID.${PROJECT_NAME//-/_}"   # un tiret est interdit dans un package Java
DB_NAME="${PROJECT_NAME//-/_}"             # idem dans un nom de base, plus simple à taper dans psql

PORTS=("$API_PORT" "$NG_PORT" "$WEB_PORT" "$DB_PORT" "$MAIL_UI_PORT" "$SMTP_PORT")
for p in "${PORTS[@]}"; do
  [[ "$p" =~ ^[0-9]+$ ]] && (( p >= 1024 && p <= 65535 )) || die "port '$p' invalide (1024 à 65535)."
done
(( $(printf '%s\n' "${PORTS[@]}" | sort -u | wc -l) == ${#PORTS[@]} )) \
  || die "les ports de starter.conf doivent tous être différents : ${PORTS[*]}"

for cmd in mise curl unzip openssl git sed; do
  command -v "$cmd" >/dev/null || die "commande '$cmd' introuvable."
done
command -v docker >/dev/null || warn "docker introuvable : nécessaire pour lancer la stack, pas pour générer le projet."
[[ ! -e "$BACK" && ! -e "$FRONT" ]] || die "$BACK/ ou $FRONT/ existe déjà."

# --- Confirmation ------------------------------------------------------------
cat <<EOF
Projet      : $PROJECT_NAME ($PROJECT_DESCRIPTION)
Back        : $BACK/   (package $PACKAGE, dépendances : ${SPRING_DEPS[*]})
Front       : $FRONT/  (style $NG_STYLE, SSR $NG_SSR)
Base        : $DB_NAME sur localhost:$DB_PORT
Dev local   : API http://localhost:$API_PORT/api, ng serve http://localhost:$NG_PORT
Front Docker: http://localhost:$WEB_PORT
Mailpit     : http://localhost:$MAIL_UI_PORT (SMTP $SMTP_PORT)
Dossier     : $PWD
             → les fichiers du starter (init.sh, starter.conf, templates/) seront supprimés
             → le dépôt Git du starter sera remplacé par un dépôt neuf
EOF
if ! $YES; then
  read -rp "Continuer ? [o/N] " answer
  [[ "$answer" =~ ^[oOyY]$ ]] || { echo "Annulé."; exit 0; }
fi

# Remplace les marqueurs __XXX__ d'un modèle : render <source> <destination>
esc() { printf '%s' "$1" | sed -e 's/[\/&|\\]/\\&/g'; }
render() {
  sed -e "s|__PROJECT_NAME__|$(esc "$PROJECT_NAME")|g" \
      -e "s|__PROJECT_DESCRIPTION__|$(esc "$PROJECT_DESCRIPTION")|g" \
      -e "s|__GROUP_ID__|$(esc "$GROUP_ID")|g" \
      -e "s|__PACKAGE__|$(esc "$PACKAGE")|g" \
      -e "s|__DB_NAME__|$(esc "$DB_NAME")|g" \
      -e "s|__API_PORT__|$(esc "$API_PORT")|g" \
      -e "s|__NG_PORT__|$(esc "$NG_PORT")|g" \
      -e "s|__WEB_PORT__|$(esc "$WEB_PORT")|g" \
      -e "s|__DB_PORT__|$(esc "$DB_PORT")|g" \
      -e "s|__MAIL_UI_PORT__|$(esc "$MAIL_UI_PORT")|g" \
      -e "s|__SMTP_PORT__|$(esc "$SMTP_PORT")|g" \
      "$1" > "$2"
}

# --- 1. Outils ---------------------------------------------------------------
step "Installation des outils de mise.toml"
mise trust
mise install
JAVA_VERSION=$(mise current java | grep -oE '[0-9]+' | head -1)
[[ -n "$JAVA_VERSION" ]] || die "version de Java introuvable dans mise."

# --- 2. Back -----------------------------------------------------------------
step "Génération du back ($BACK, Java $JAVA_VERSION)"
mkdir "$BACK"
curl -fsS https://start.spring.io/starter.zip \
  -d type=maven-project \
  -d language=java \
  -d packaging=jar \
  -d javaVersion="$JAVA_VERSION" \
  -d groupId="$GROUP_ID" \
  -d artifactId="$BACK" \
  -d name="$PROJECT_NAME" \
  --data-urlencode description="$PROJECT_DESCRIPTION" \
  -d packageName="$PACKAGE" \
  -d configurationFileFormat=yaml \
  -d dependencies="$(IFS=,; echo "${SPRING_DEPS[*]}")" \
  -o "$BACK/starter.zip"
unzip -q "$BACK/starter.zip" -d "$BACK"
rm "$BACK/starter.zip"
chmod +x "$BACK/mvnw"

RES="$BACK/src/main/resources"
rm -f "$RES/application.properties"
render templates/back/application.yaml "$RES/application.yaml"
mkdir -p "$RES/db/migration"
cp templates/back/V1__init.sql "$RES/db/migration/"
# Code de départ : endpoint public /api/health + configuration Spring Security
JAVA_DIR="$BACK/src/main/java/${PACKAGE//.//}"
while IFS= read -r src; do
  rel="${src#templates/back/java/}"
  mkdir -p "$JAVA_DIR/$(dirname "$rel")"
  render "$src" "$JAVA_DIR/$rel"
done < <(find templates/back/java -name '*.java')
render templates/back/Dockerfile "$BACK/Dockerfile"
cp templates/back/.dockerignore "$BACK/"

# --- 3. Front ----------------------------------------------------------------
step "Génération du front ($FRONT)"
# --defaults + options explicites : aucune question posée, résultat reproductible
NG_CLI_ANALYTICS=false mise exec -- ng new "$FRONT" \
  --skip-git --style="$NG_STYLE" --ssr="$NG_SSR" --defaults

render templates/front/Dockerfile "$FRONT/Dockerfile"
render templates/front/proxy.conf.json "$FRONT/proxy.conf.json"
cp templates/front/{nginx.conf,.dockerignore} "$FRONT/"

# ng serve : port NG_PORT et proxy.conf.json, sans option à retaper
mise exec -- node -e '
  const fs = require("fs"), [file, name, port] = process.argv.slice(1);
  const json = JSON.parse(fs.readFileSync(file, "utf8"));
  const serve = json.projects?.[name]?.architect?.serve;
  if (!serve) process.exit(1);
  serve.options = { ...serve.options, port: Number(port), proxyConfig: "proxy.conf.json" };
  fs.writeFileSync(file, JSON.stringify(json, null, 2) + "\n");
' "$FRONT/angular.json" "$FRONT" "$NG_PORT" \
  || warn "angular.json non modifié : utiliser ng serve --port $NG_PORT --proxy-config proxy.conf.json"

# --- 4. Racine ---------------------------------------------------------------
step "Fichiers du projet (compose.yaml, README.md, .env)"
render templates/root/compose.yaml compose.yaml
render templates/root/README.md README.md
render templates/root/.env.example .env.example
cp templates/root/{.gitignore,.gitattributes} .
if [[ -e .env ]]; then
  warn ".env existe déjà : conservé tel quel."
else
  sed "s|^POSTGRES_PASSWORD=.*|POSTGRES_PASSWORD=$(openssl rand -hex 24)|" .env.example > .env
  chmod 600 .env
fi

# --- 5. Versions dans les Dockerfiles ---------------------------------------
step "Report des versions de mise.toml dans les Dockerfiles"
mise run sync-versions

# --- 6. Git et nettoyage -----------------------------------------------------
step "Nouveau dépôt Git et suppression des fichiers du starter"
rm -rf .git templates starter.conf
git init -q -b main
rm -- "$0"   # en dernier : bash a déjà ouvert le script, il peut finir de l'exécuter
trap - ERR

cat <<EOF

$(printf '\033[1;32m')Projet $PROJECT_NAME prêt.$(printf '\033[0m')

À ajouter à la main dans $BACK/pom.xml si besoin (absents de start.spring.io) :
  - org.springdoc:springdoc-openapi-starter-webmvc-ui  : Swagger UI
  - io.jsonwebtoken:jjwt-api / jjwt-impl / jjwt-jackson : tokens JWT

Tester l'API (une fois lancée, voir ci-dessous) :
  Public         : curl http://localhost:$API_PORT/api/health     → {"status":"UP"}
  Tout le reste  : authentification requise → 401 sur http://localhost:$API_PORT/api/...
                   Rien n'est encore branché : à mettre en place dans $BACK/src/main/java/${PACKAGE//.//}/config/SecurityConfig.java

Développer en local :
  docker compose up -d db mailpit
  cd $BACK && ./mvnw spring-boot:run     # API : http://localhost:$API_PORT/api
  cd $FRONT && ng serve                  # front : http://localhost:$NG_PORT

Ou toute la stack : docker compose up -d --build   → http://localhost:$WEB_PORT
Mails capturés (Mailpit) : http://localhost:$MAIL_UI_PORT

Premier commit : git add -A && git commit -m "Initialisation du projet"
EOF
