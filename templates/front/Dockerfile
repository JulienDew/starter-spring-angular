# =============================================================================
# Front Angular — build multi-stage
#   Étape 1 : Node + Angular CLI → dist/__PROJECT_NAME__-front/browser
#   Étape 2 : Nginx seul + les fichiers statiques (Node et le code source sont jetés)
# =============================================================================

# Version de Node : reportée depuis mise.toml par `mise run sync-versions`
ARG NODE_VERSION=__SYNC__

# --- Étape 1 : build ---------------------------------------------------------
FROM node:${NODE_VERSION}-alpine AS build
WORKDIR /app

# package*.json d'abord : node_modules est dans une couche à part,
# réutilisée tant que les dépendances ne changent pas.
COPY package.json package-lock.json ./
RUN npm ci

COPY . .
RUN npx ng build                       # Angular CLI du package-lock.json : même version qu'en local

# --- Étape 2 : exécution -----------------------------------------------------
# Image Nginx « unprivileged » : ne tourne pas en root et écoute sur 8080
FROM nginxinc/nginx-unprivileged:stable-alpine

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist/__PROJECT_NAME__-front/browser /usr/share/nginx/html

EXPOSE 8080
