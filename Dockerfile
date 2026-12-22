# maven:3.9.8-eclipse-temurin-21
FROM maven@sha256:de18e4e51396ad9266f76669779ed6d6b49fbb0f45ed6f39169d87378d548d7d AS build

WORKDIR /project

COPY pom.xml /project/pom.xml
RUN mvn -B -q -e -DskipTests dependency:go-offline

COPY src /project/src
RUN mvn -B -q -DskipTests package

# eclipse-temurin:21.0.13.1_2-jre
FROM eclipse-temurin@sha256:29a28010cbba870b62ada5c495c258393aef8476c9ba886059de4901024bbd6b

WORKDIR /work

# Correções de segurança da base publicadas depois da imagem entram em cada build.
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get upgrade -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/* \
    && useradd -r -u 1001 -g root -d /work -s /sbin/nologin appuser \
    && chown -R 1001:0 /work

COPY --from=build /project/target/*.jar /work/app.jar
RUN chown 1001:0 /work/app.jar

USER 1001

EXPOSE 8080

ENV JAVA_OPTS="-XX:MaxRAMPercentage=75.0"

CMD ["sh", "-c", "java $JAVA_OPTS -jar /work/app.jar"]
