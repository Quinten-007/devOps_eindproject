# DevOps eindproject

Self-hosted omgeving voor mijn DevOps-eindwerk: meerdere diensten achter één reverse proxy op een Azure VM (`quinten.tech`), met aandacht voor beveiliging, versleutelde back-ups en automatische deployment.

- **Uitgebreide documentatie:** [docs.quinten.tech](https://docs.quinten.tech)
- **Voortgang, keuzes en bewijzen:** [docs/logboek.md](docs/logboek.md)

## Diensten

| Dienst                       | Adres                                              | Map                   | Doel                                                       |
| ---------------------------- | -------------------------------------------------- | --------------------- | ---------------------------------------------------------- |
| Traefik                      | `traefik.quinten.tech`                             | `apps/traefik`        | Reverse proxy, HTTPS (Let's Encrypt), headers & basic auth |
| Todo-app (eigen app + MySQL) | [todo.quinten.tech](https://todo.quinten.tech)     | `apps/todo-app`       | Takenlijst (afgeschermd met basic auth)                    |
| Statische site               | [docs.quinten.tech](https://docs.quinten.tech)     | `apps/statische-site` | Publieke documentatie van de setup                         |
| Vaultwarden                  | [vault.quinten.tech](https://vault.quinten.tech)   | `apps/vaultwarden`    | Wachtwoordmanager                                          |
| Uptime Kuma                  | [status.quinten.tech](https://status.quinten.tech) | `apps/uptime-kuma`    | Monitoring en certificaatcontrole                          |
| Memos                        | [notes.quinten.tech](https://notes.quinten.tech)   | `apps/memos`          | Notities                                                   |

## Beheer & automatisering

- **Scripts (`scripts/`):** `up.sh` en `down.sh` starten en stoppen de volledige stack; `backup.sh` en `restore.sh` verzorgen versleutelde GPG-back-ups (AES-256) van de database en volumes.
- **CI/CD (`.github/workflows/deploy.yml`):** Elke push naar `main` valideert eerst de scripts, compose-bestanden en Docker-builds, en rolt daarna automatisch via SSH uit naar de Azure VM inclusief een rooktest op `docs.quinten.tech`.

## Starten

Elke map met `.env.example` heeft een eigen `.env` nodig (niet in Git). Maak die aan met eigen, willekeurige waarden (`openssl rand -hex 24`).

```bash
bash scripts/up.sh
```
