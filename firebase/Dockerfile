FROM node:22-trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends openjdk-21-jre-headless ca-certificates \
    && rm -rf /var/lib/apt/lists/*
RUN npm install -g firebase-tools@16.0.1
WORKDIR /home/node
USER node
ENV CI=true
RUN firebase setup:emulators:firestore && firebase setup:emulators:ui
COPY firebase.json firestore.indexes.json firestore.rules ./
CMD ["firebase", "emulators:start", "--only", "firestore", "--project", "demo-sadari"]
