# =============================================================================
# API Spring Boot — build multi-stage
#   Étape 1 : JDK + wrapper Maven → target/*.jar
#   Étape 2 : JRE seul + le JAR   (le JDK, Maven et le code source sont jetés)
# =============================================================================

# Version de Java : reportée depuis mise.toml par `mise run sync-versions`
ARG JAVA_VERSION=__SYNC__

# --- Étape 1 : build ---------------------------------------------------------
FROM eclipse-temurin:${JAVA_VERSION}-jdk AS build
WORKDIR /app

# Wrapper Maven et pom.xml d'abord : les dépendances sont téléchargées dans une
# couche à part, réutilisée tant que le pom.xml ne change pas.
COPY mvnw pom.xml ./
COPY .mvn .mvn
RUN chmod +x mvnw && ./mvnw -q dependency:go-offline

# Puis le code : seule cette partie est refaite quand le code change.
COPY src src
RUN ./mvnw -q package -DskipTests      # tests lancés ailleurs (CI) : pas de base pendant le build

# --- Étape 2 : exécution -----------------------------------------------------
FROM eclipse-temurin:${JAVA_VERSION}-jre
WORKDIR /app

# Ne pas tourner en root
RUN groupadd --system app && useradd --system --gid app --no-create-home app
USER app

COPY --from=build /app/target/*.jar app.jar

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
