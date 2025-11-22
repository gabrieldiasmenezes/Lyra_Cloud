# ============================
# STAGE 1 - Build da aplicação
# ============================
FROM gradle:8.6-jdk21 AS builder
WORKDIR /home/gradle/project

# Copia todo o projeto
COPY --chown=gradle:gradle . .

# Gera o JAR
RUN gradle clean bootJar --no-daemon


# ======================================
# STAGE 2 - Runtime (imagem final leve)
# ======================================
FROM eclipse-temurin:21-jre-jammy

# Define ARG do jar e copia a aplicação
ARG JAR_FILE=/home/gradle/project/build/libs/*.jar
COPY --from=builder ${JAR_FILE} /app/app.jar

# Variáveis padrão (boas para local e segurança)
ENV SERVER_PORT=8080

# Exposição da porta da aplicação
EXPOSE 8080

# ENTRYPOINT
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
