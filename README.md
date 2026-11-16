# DevOps eindproject

Self-hosted omgeving voor mijn DevOps-eindwerk: meerdere diensten achter een reverse proxy met HTTPS, met aandacht voor beveiliging, back-ups en automatische deployment.

- Voortgang en beslissingen: [docs/logboek.md](docs/logboek.md)
- [statische-site](apps/statische-site/)
- [todo-app](apps/todo-app/)
- [memos](apps/memos)
- [uptime-kuma](apps/uptime-kuma/)
- [vaultwaren](apps/vaultwarden/)

## Starten

```bash
cd [folder]
docker compose up -d --build
```

## Hulpmiddelen

Voor begeleiding en foutopsporing heb ik Claude (AI-assistent) gebruikt. Alle stappen heb ik zelf uitgevoerd en getest.
