# maven:3.9.16-eclipse-temurin-21
FROM maven@sha256:99e61abcff91a9b1333463bd8451fb18495d6eba9250ac66a338b518f8278320 AS build

WORKDIR /project

COPY pom.xml /project/pom.xml
RUN mvn -B -q -e -DskipTests dependency:go-offline

COPY src /project/src
RUN mvn -B -q -DskipTests package

# eclipse-temurin:21.0.13.1_2-jre
FROM eclipse-temurin@sha256:29a28010cbba870b62ada5c495c258393aef8476c9ba886059de4901024bbd6b

WORKDIR /work

# Correções de segurança da base publicadas depois da imagem entram em cada build.
# O pebble (/usr/bin/pebble), supervisor de serviços que a base traz fora do dpkg, sai da imagem: a
# aplicação sobe a JVM direto e não o usa, e o binário carrega falhas da stdlib do Go que o apt não
# corrige. Sem -f de propósito: se uma base nova deixar de trazê-lo, o build falha e avisa que esta
# remoção pode sair.
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get upgrade -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/* \
    && rm /usr/bin/pebble \
    && useradd -r -u 1001 -g root -d /work -s /sbin/nologin appuser \
    && chown -R 1001:0 /work

COPY --from=build /project/target/*.jar /work/app.jar
RUN chown 1001:0 /work/app.jar

USER 1001

EXPOSE 8080

ENV JAVA_OPTS="-XX:MaxRAMPercentage=75.0"

CMD ["sh", "-c", "java $JAVA_OPTS -jar /work/app.jar"]
