FROM node:22-trixie-slim
RUN npm install -g firebase-tools@16.0.1
WORKDIR /home/node
USER node
ENV CI=true
RUN firebase setup:emulators:firestore && firebase setup:emulators:ui
# Firestore emulator 1.23 is compiled for Java 25.
COPY --from=eclipse-temurin:25-jre /opt/java/openjdk /opt/java/openjdk
ENV JAVA_HOME=/opt/java/openjdk PATH="/opt/java/openjdk/bin:${PATH}"
COPY firebase.json firestore.indexes.json firestore.rules ./
CMD ["firebase", "emulators:start", "--only", "firestore", "--project", "demo-sadari"]
