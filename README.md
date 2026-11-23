# DevOps eindproject

Self-hosted omgeving voor mijn DevOps-eindwerk: meerdere diensten achter een reverse proxy, met aandacht voor beveiliging, back-ups en automatische deployment.

Voortgang en beslissingen: [docs/logboek.md](docs/logboek.md)

## Diensten

| Dienst                              | Map                                         | Doel                               |
| ----------------------------------- | ------------------------------------------- | ---------------------------------- |
| Traefik                             | [apps/traefik](apps/traefik/)               | reverse proxy, HTTPS en basic auth |
| Todo-app (eigen applicatie + MySQL) | [apps/todo-app](apps/todo-app/)             | takenlijst                         |
| Statische site                      | [apps/statische-site](apps/statische-site/) | uitleg over de setup               |
| Vaultwarden                         | [apps/vaultwarden](apps/vaultwarden/)       | wachtwoordmanager                  |
| Uptime Kuma                         | [apps/uptime-kuma](apps/uptime-kuma/)       | monitoring                         |
| Memos                               | [apps/memos](apps/memos/)                   | notities                           |

Scripts voor starten en back-ups staan in [scripts/](scripts/).

## Starten

Elke map met `.env.example` heeft een eigen `.env` nodig (niet in Git). Maak die aan met eigen, willekeurige waarden (`openssl rand -hex 24`).

```bash
bash scripts/up.sh
```

Het script maakt het gedeelde netwerk `proxy_net` aan en start alle diensten, met Traefik als laatste.

## Hulpmiddelen

Voor begeleiding en foutopsporing heb ik Claude (AI-assistent) gebruikt. Alle stappen heb ik zelf uitgevoerd en getest.
