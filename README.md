# DevOps eindproject

Self-hosted omgeving voor mijn DevOps-eindwerk: meerdere diensten achter een reverse proxy met HTTPS, met aandacht voor beveiliging, back-ups en automatische deployment.

- Voortgang en beslissingen: [docs/logboek.md](docs/logboek.md)
- todo-app: [apps/todo-app/](apps/todo-app/)

## Starten

```bash
cd todo-app
cp .env.example .env     # vul de wachtwoorden in
docker compose up -d --build
```

Open daarna http://localhost:8080.

## Hulpmiddelen

Voor begeleiding en foutopsporing heb ik Claude (AI-assistent) gebruikt. Alle stappen heb ik zelf uitgevoerd en getest.
