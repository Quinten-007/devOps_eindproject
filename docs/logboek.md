# logboek DevOps eindproject

## 2026-10-29: Git-repository opgezet en gekoppeld aan mijn GitHub

### Doel

voor ik officieel start aan het project al een versiebeheer omgeving klaarzetten, zodanig dat wanneer ik echt start er geen problemen kunnen opduiken.

### Uitgevoerde stappen

1. Lokale map aangemaakt op host
2. Repository aangemaakt op mijn GitHub
3. Lokale map gekoppeld:

   ```bash
    git init
    git branch -M main
    git remote add origin git@github.com:[user-name]/[repository-name]
   ```

### Resultaat

Repository is bereikbaar op https://github.com/Quinten-007/devOps_eindproject en de branch `main` volgt `origin/main`. wanneer ik dus vervolgets werk kan ik telkens mijn werk veilig opslaan.

## 2026-10-29: .gitignore toegevoegd

### Doel

Voorkomen dat gevoelige of onnodige bestanden (secrets, sleutels, Terraform-state) per ongeluk in de Git-history terechtkomen.

### Uitgevoerde stappen

1. Gecontroleerd met `ls -a` of er al een `.gitignore` bestond (dat was niet zo).
2. `.gitignore` aangemaakt met regels voor:
   - secrets: `.env`, `.env.*`, `*.key`, `*.pem`, `secrets/`, `*.secret`
   - Terraform: `*.tfstate`, `*.tfstate.*`, `.terraform/`
   - editor- en OS-bestanden: `.vscode/`, `.idea/`, `.DS_Store`, `Thumbs.db`
3. Bestand gecommit en gepusht:

   ```bash
   git add .gitignore
   git commit -m ".gitignore toegevoegd"
   git push
   ```

### Probleem en oplossing

- **Probleem:** `git push` werd geweigerd met `! [rejected] main -> main (fetch first)` omdat ik aanpassingen heb gemaakt in de webiterface van github en niet lokaal eerst een pull heb gedaan.
- **Oorzaak:** `README.md` en `docs/logboek.md` waren rechtstreeks op GitHub aangepast, waardoor de remote een commit bevatte die lokaal ontbrak.
- **Oplossing:** eerst `git pull --no-rebase` uitgevoerd, de merge bevestigd in Vim (`:wq`) en daarna opnieuw `git push`.
- **Les:** altijd eerst `git pull` doen voor het werken, zeker als er ook via de GitHub-webinterface wordt bewerkt.
- **hulpmidel** claude AI voor me te begeleiden de error optelossen.

### Beveiligingsmaatregelen

- `.gitignore` houdt secrets, sleutels en Terraform-state uit versiebeheer.
- Beperking: `.gitignore` werkt enkel voor bestanden die Git nog niet volgt. Een secret die al gecommit is, blijft in de history en moet als gelekt beschouwd en vervangen worden.

### Resultaat

`.gitignore` staat in de repository op `main`, en lokale en remote branch zijn weer gelijk.

## 2026-11-12: Eigen todo-app toegevoegd aan de repository

### Doel

De zelfgeschreven todo-app (frontend, backend en MySQL-database) in de repository zetten. Dit is de eigen applicatie met database uit de projectopdracht.

### Uitgevoerde stappen

1. Backend (Node.js, Express, TypeScript, mysql2) en frontend (Vite, TypeScript) in de map `todo-app/` geplaatst.
2. `.gitignore` uitgebreid met `node_modules/`, `dist/` en de uitzondering `!.env.example`, zodat een voorbeeldbestand wel in Git komt maar echte secrets niet.
3. Gecontroleerd met `git check-ignore -v` en `git status --short` dat `node_modules` en `.env` genegeerd worden en `.env.example` niet.
4. Eerste commit gemaakt als baseline: "todo-app toegevoegd (lokale versie)".

### Probleem en oplossing

- **Probleem:** `mv todo-app apps/todo` gaf `Permission denied`.
- **Oorzaak:** op Windows hield een proces (dev-server of editor) bestanden in de map vast.
- **Oplossing:** het verplaatsen is enkel cosmetisch, dus de app blijft voorlopig in `todo-app/`. Eventueel later te verplaatsen met `git mv`.

### Beveiligingsmaatregelen

- `node_modules` blijft buiten Git. Deze bevatten Windows-binaries en horen niet in een Linux-image.
- Les: de eerste commit bevatte lokale ontwikkelgegevens (`root`/`root`) in `db.ts`. Die staan nu in de history. Ze worden nooit op de server gebruikt en vervangen door aparte gegevens in een `.env`.

### Resultaat

De app staat op GitHub en kan lokaal draaien.

---

## 2026-11-12: Configuratie uit de code gehaald en databaseschema vastgelegd

### Doel

De app geschikt maken voor deployment. Er mag geen configuratie of wachtwoord meer in de code staan, en het databaseschema moet reproduceerbaar zijn op een lege server.

### Uitgevoerde stappen

1. `db.ts` leest host, poort, gebruiker, wachtwoord en databasenaam uit omgevingsvariabelen. De functie `requireEnv` laat de app crashen als een variabele ontbreekt, in plaats van stil met `undefined` te verbinden.
2. `app.ts` luistert op `0.0.0.0` (nodig in een container) met poort uit de omgeving, en kreeg een `/health`-endpoint voor monitoring en healthchecks.
3. CORS verwijderd. De frontend gebruikt nu het relatieve pad `/api/todos`. Lokaal stuurt de Vite-proxy (`vite.config.ts`) dat door naar de backend, in productie doet de reverse proxy dat.
4. `.env` (lokaal, genegeerd) en `.env.example` (in Git, zonder waarden) aangemaakt.
5. Het databaseschema vastgelegd in `db/init.sql` en de lokale tabel aangepast zodat `completed` en `created_at` `NOT NULL` zijn, met defaults.
6. Getest: `/health` geeft `ok`, `/todos` geeft een lege lijst en de frontend werkt via de proxy.

### Probleem en oplossing

- **Probleem 1:** TypeScript klaagde dat `process.env.X` van het type `string | undefined` is.
- **Oplossing:** de hulpfunctie `requireEnv`, die altijd een `string` teruggeeft of een fout gooit.
- **Probleem 2:** MySQL Workbench gaf `Error Code: 1175` (safe update mode) bij een `UPDATE` zonder sleutelkolom.
- **Oplossing:** `id > 0` toegevoegd aan de `WHERE`, zodat safe mode de query toelaat. De beveiliging bleef aan.

### Beveiligingsmaatregelen

- Geen wachtwoorden of hostnamen meer in de code.
- `.env.example` toont welke variabelen nodig zijn, zonder echte waarden.
- Strikter databaseschema (`NOT NULL`) voorkomt onverwachte `NULL`-waarden.

### Resultaat

De app draait volledig op omgevingsvariabelen en het schema staat in Git.

---

## 2026-11-12: Containerisatie met Docker Compose

### Doel

De todo-app in containers laten draaien, met de database enkel intern bereikbaar, zoals de opdracht vraagt.

### Uitgevoerde stappen

1. `.dockerignore` in backend en frontend, zodat `node_modules`, `dist` en `.env` nooit in een image terechtkomen.
2. Backend-`Dockerfile`: `node:22-alpine`, `npm ci`, draait als gebruiker `node` en niet als root.
3. Frontend-`Dockerfile`: multi-stage build. Vite bouwt de app en nginx serveert ze. `nginx.conf` stuurt `/api/` door naar de backend.
4. `docker-compose.yml` met drie services (`db`, `backend`, `frontend`):
   - `db` heeft geen gepubliceerde poort en hangt enkel aan het `internal`-netwerk
   - MySQL maakt een eigen gebruiker aan in plaats van `root` te gebruiken
   - `init.sql` wordt automatisch uitgevoerd op een lege database
   - data staat in het volume `db_data`
   - healthchecks voor `db` en `backend`, en de backend start pas als de database `healthy` is
   - alleen de frontend publiceert een poort (8080, enkel om lokaal te testen)
5. Wachtwoorden staan in `todo-app/.env` (niet in Git). `.env.example` staat wel in Git.
6. Gestart met `docker compose up --build` en gecontroleerd met `docker compose ps`.

### Probleem en oplossing

- **Probleem 1:** `docker compose up` faalde met `lookup auth.docker.io: no such host` bij het ophalen van `mysql:8.4`.
- **Oorzaak:** DNS- of verbindingsprobleem op mijn laptop, geen fout in de bestanden.
- **Oplossing:** Van het schoolnetwerk overgeschakeld op mijn persoonlijke hotspot.
- **Probleem 2:** `npm ci` faalde in de frontend-build met `Missing: @emnapi/core ... from lock file`.
- **Oorzaak:** de `package-lock.json` was op Windows gemaakt en miste optionele pakketten voor Linux. `npm ci` weigert dan te installeren.
- **Oplossing:** `node_modules` en `package-lock.json` verwijderd en `npm install` opnieuw uitgevoerd, daarna de lockfile gecommit. `npm ci` blijft in de Dockerfile voor reproduceerbare builds.

### Beveiligingsmaatregelen

- De database is niet publiek bereikbaar: bij `docker compose ps` heeft `db` geen poort met een pijl (`->`), alleen intern.
- Backend draait niet als root.
- Eigen databasegebruiker met enkel toegang tot `todo_db`.
- Secrets staan enkel in `.env`, buiten Git.

### Resultaat

`docker compose ps` toont `db` en `backend` als `healthy` en `frontend` als `running`. De app werkt op `http://localhost:8080` en taken blijven bewaard na `docker compose down` en `up`.

![docker compose ps](img/compose-ps.png)

container opstarten:

```bash
$ docker compose up -d
$ docker compose down
```

## 2026-11-14: Extra diensten toegevoegd en projectstructuur aangepast

### Doel

De overige diensten voorbereiden die ik zelf gebruik en die later achter de reverse proxy komen. Samen met de todo-app zijn dat vier van de vijf verplichte diensten.

### Uitgevoerde stappen

1. Alles verplaatst naar `apps/`, met één map en één compose-bestand per dienst:
   - `apps/todo-app`
   - `apps/statische-site`: pagina die mijn setup uitlegt (verplichte dienst)
   - `apps/vaultwarden`: wachtwoordmanager
   - `apps/uptime-kuma`: monitoring
2. Een extern Docker-netwerk `proxy_net` gedefinieerd waar alle diensten aan hangen die later via de reverse proxy bereikbaar zijn. De database van de todo-app hangt er bewust niet aan.
3. Projectnaam (`name: todo-app`) en vaste containernamen (`todo-db`, `todo-backend`, `todo-frontend`) vastgelegd. De servicenamen (`db`, `backend`, `frontend`) blijven de DNS-namen binnen het netwerk.
4. Versies van de images vastgezet (geen `latest`), zodat builds reproduceerbaar zijn.

### Keuzes en beveiliging per dienst

- **Statische site:** `read_only: true`, schrijfbare mappen als `tmpfs`, inhoud en configuratie als `:ro` gemount, `server_tokens off` en de headers `X-Frame-Options`, `X-Content-Type-Options` en `Referrer-Policy`.
- **Vaultwarden:** registratie uitgeschakeld (`SIGNUPS_ALLOWED=false`), `DOMAIN` met `https://` (de web-vault vereist HTTPS) en data in een eigen volume.
- **Uptime Kuma:** geen toegang tot de Docker-socket, data in een eigen volume.
- **Todo-app:** database enkel op het interne netwerk, zonder gepubliceerde poort.

### Resultaat

Alle diensten draaien lokaal met een eigen compose-bestand. De reverse proxy, authenticatie en de vijfde dienst volgen nog.

### Bekende openstaande punten

- Alle diensten publiceren nog een poort voor lokaal testen (8080, 8081, 3001 en 8082). Op de server verdwijnen die zodra de reverse proxy draait. Anders omzeilt Docker de firewall.
- `proxy_net` moet eerst aangemaakt worden (`docker network create proxy_net`). Dat komt in het deploy-script.

---

## 2026-11-14: Incident, secrets in Git en herstel

### Wat er gebeurde

Mijn root-`.gitignore` was verdwenen. Daardoor kwamen bij `git add .` in de repository terecht:

- drie `.env`-bestanden (`apps/todo-app/.env`, `apps/todo-app/backend/.env` en `apps/vaultwarden/.env`)
- ongeveer 1000 bestanden uit `node_modules`
- een zip-bestand met mijn projectmappen, inclusief `.env`-bestanden

De repository was op dat moment publiek.

### Hoe ik het ontdekte

Een controle met `git ls-files | grep -E '(^|/)\.env$'` toonde de `.env`-bestanden, en `git status --short` toonde dat Git `node_modules` niet meer negeerde. Een `cat .gitignore` bevestigde dat het bestand niet meer bestond.

### Herstel

1. Repository tijdelijk op private gezet <<controleer of je dit gedaan hebt>>.
2. `.gitignore` opnieuw aangemaakt (secrets, `node_modules/`, `dist/`, `*.zip` en de uitzondering `!.env.example`).
3. Gecontroleerd met `git check-ignore -v` dat `.env` en `node_modules` genegeerd worden, en dat `.env.example` dat niet wordt.
4. Bestanden uit de index gehaald, zonder ze lokaal te verwijderen:
   ```bash
   git rm --cached <bestanden>
   ```
5. Alle geheimen uit die bestanden als gelekt beschouwd en vervangen (zie hieronder).

### Geheimen vervangen

| Geheim                             | Aanpak                                                                                 |
| ---------------------------------- | -------------------------------------------------------------------------------------- |
| MySQL-wachtwoorden van de todo-app | nieuw willekeurig gegenereerd, database opnieuw opgebouwd met `docker compose down -v` |
| Vaultwarden `ADMIN_TOKEN`          | nieuw wachtwoord, opgeslagen als Argon2-hash in plaats van platte tekst                |

Wachtwoorden genereer ik met `openssl rand -hex 24`. Ik verzin ze niet zelf en bewaar ze in een wachtwoordmanager die niet mijn eigen Vaultwarden is. De waarden staan nergens in dit logboek.

### Problemen onderweg

- **Probleem:** `docker run ... /vaultwarden hash` faalde met `C:/Program Files/Git/vaultwarden: no such file or directory`.
- **Oorzaak:** Git Bash op Windows zet absolute paden in argumenten automatisch om naar Windows-paden.
- **Oplossing:** `MSYS_NO_PATHCONV=1` voor het commando, of een dubbele slash.
- **Les:** een nieuwe `.env` heeft geen effect op een bestaande MySQL-database. MySQL leest de wachtwoorden enkel bij een leeg volume, dus de database moest opnieuw opgebouwd worden.

### Wat ik hiervan leer

- `git status --short` altijd bekijken **vóór** `git add .`. Honderden bestanden of een `.env` betekent stoppen.
- Na elke wijziging aan `.gitignore` controleren met `git check-ignore -v`.
- Een secret die in Git is beland, is gelekt. Het verwijderen uit de laatste commit volstaat niet, want de geschiedenis blijft bestaan. Vervangen is de echte oplossing.
- Meerdere beschermingslagen: een `.gitignore` per dienstmap naast die in de root <<voeg toe als je het gedaan hebt>>, en secret scanning met push protection op GitHub <<aanvinken als je het gedaan hebt>>.

### Beveiligingsmaatregelen

- `.gitignore` hersteld, met `*.zip` erbij
- geheimen gegenereerd in plaats van zelf verzonnen
- `ADMIN_TOKEN` als Argon2-hash
- repository op private <<controleer>>

### Resultaat

Er staan geen geheimen meer in de laatste commit en de oude waarden zijn vervangen. Alle diensten werken nog.

---

## Volgende stappen

- vijfde dienst kiezen (iets dat ik echt gebruik)
- reverse proxy met HTTPS (Caddy) lokaal opzetten op `proxy_net`
- authenticatie toevoegen voor de diensten
- VPS en domein kiezen
- server beveiligen (SSH-keys, firewall, Fail2ban, automatische updates)
- back-upstrategie met een geteste restore
- automatisering van de deployment (script, Ansible, CI/CD)
- alle `ports:` verwijderen zodra de proxy draait

---

## 2026-11-20: Vijfde dienst (Memos) en reverse proxy (Traefik) met authenticatie opgezet

### Doel

De vijfde dienst (Memos voor snelle Markdown-notities) toevoegen, Traefik als centrale reverse proxy opzetten op `proxy_net`, alle directe `ports:` bij de onderliggende diensten verwijderen en beveiligingsheaders, rate limiting en basic auth configureren.

### Uitgevoerde stappen

1. **Memos toegevoegd (`apps/memos`):** image `neosmemo/memos` met vastgepinde versie, eigen SQLite-volume `memos_data` en aangesloten op `proxy_net`. Direct na het opstarten het eerste beheerdersaccount aangemaakt en nieuwe registraties uitgeschakeld.
2. **Traefik opgezet (`apps/traefik`):**
   - Dynamische configuratie via een bestand (`dynamic/services.yml`, file provider) in plaats van Docker-labels, zodat geen enkele container toegang nodig heeft tot `/var/run/docker.sock`.
   - Automatische HTTP-naar-HTTPS redirect (poort 80 naar 443) en Let's Encrypt TLS-certificaten via de HTTP-challenge (`traefik_letsencrypt`).
   - Middlewares geconfigureerd: `secure-headers` (HSTS, `contentTypeNosniff`, `frameDeny`, `referrerPolicy`) op alle routes, en `rate-limit` (60/min, burst 30) + `auth` (basic auth met bcrypt-hash in `auth/users` buiten Git) op `todo` en het Traefik-dashboard.
3. **Poorten opgeschoond:** bij `todo-app`, `statische-site`, `vaultwarden`, `uptime-kuma` en `memos` alle host-poortmappings (`ports:`) verwijderd zodat alleen Traefik poort 80 en 443 publiceert.
4. **Beheerscripts aangemaakt:** `scripts/up.sh` en `scripts/down.sh` om de hele stack gecontroleerd op te starten (inclusief controle op `.env`-bestanden en aanmaak van `proxy_net`) en af te sluiten.

### Probleem en oplossing

- **Probleem:** Memos toonde een leeg scherm wanneer basic auth en rate limiting als middleware op de route stonden.
- **Oorzaak:** De webapplicatie van Memos doet eigen API-calls die botsten met de extra basic-auth-laag van Traefik.
- **Oplossing:** Basic auth en rate limiting weggehaald op de Memos-route (net als bij Vaultwarden). Omdat Memos een eigen login heeft en registratie uitstaat, blijft de toegang afgeschermd.

### Beveiligingsmaatregelen

- Geen toegang tot `/var/run/docker.sock` voor Traefik of Uptime Kuma.
- Alleen Traefik heeft gepubliceerde poorten (80 en 443); alle applicaties en de MySQL-database zijn enkel intern bereikbaar.
- Wachtwoorden voor basic auth staan als bcrypt-hash buiten Git (`apps/traefik/auth/users`).

### Resultaat

Alle vijf diensten draaien achter Traefik en zijn voorbereid op publieke HTTPS-hosting.

---

## 2026-11-28: Azure VM ingericht, domein gekoppeld en productie-HTTPS geactiveerd

### Doel

Een publiek bereikbare cloudserver opzetten, beveiligen en alle diensten met geldige Let's Encrypt-certificaten live brengen onder `quinten.tech`.

### Uitgevoerde stappen

1. **Infrastructuur & DNS:**
   - Azure VM aangemaakt (Azure for Students, regio Belgium Central, `Standard_B2als_v2` met 2 vCPU, 4 GiB RAM, 64 GiB SSD, Ubuntu Server 24.04 LTS) met publiek IP `74.152.66.232`.
   - Domein `quinten.tech` geactiveerd via het GitHub Student Developer Pack en een wildcard-A-record (`*`) ingesteld naar `74.152.66.232`.
2. **Server hardening:**
   - SSH-toegang beperkt tot SSH-keys (`PermitRootLogin no`, `PasswordAuthentication no`, `MaxAuthTries 3`).
   - Zowel de Azure Network Security Group als `ufw` op de server ingesteld om uitsluitend TCP 22, 80 en 443 door te laten.
   - `fail2ban` geïnstalleerd en de `sshd`-filter aangepast voor Ubuntu 24.04 (`_SYSTEMD_UNIT=ssh.service`), samen met `unattended-upgrades`, 2 GiB swap en tijdzone `Europe/Brussels`.
3. **Uitrol & SSL-certificaten:**
   - Docker Engine en Docker Compose geïnstalleerd met logrotatie (`10m`, max 3 bestanden).
   - Repository binnengehaald in `/home/quinten/devOps_eindproject`, unieke productiewachtwoorden gegenereerd in de `.env`-bestanden en eerst getest met het Let's Encrypt staging-endpoint (`ACME_CASERVER`).
   - Na geslaagde validatie overgeschakeld op de productie-CA van Let's Encrypt voor echte certificaten op alle subdomeinen (`docs`, `todo`, `vault`, `status`, `notes`, `traefik`).
4. **Monitoring:** Uptime Kuma ingericht op `status.quinten.tech` met zowel interne checks op `proxy_net` als externe HTTPS- en certificaatchecks (met acceptatie van HTTP 401 voor routes achter basic auth).

### Beveiligingsmaatregelen

- Dubbele firewall-laag (Azure NSG + UFW op de host).
- SSH-hardening met Fail2ban en automatische beveiligingsupdates.
- Unieke productiesecrets op de server (`umask 077`), volledig gescheiden van lokale ontwikkelwaarden.

### Resultaat

### Resultaat

Alle diensten zijn publiek bereikbaar via HTTPS met geldige Let's Encrypt-certificaten en worden bewaakt door Uptime Kuma.

Om te verifiëren dat de Azure Network Security Group, UFW en de Docker-netwerken correct afschermen, voerde ik vanaf mijn lokale laptop een poortscan uit met PowerShell (`Test-NetConnection`) op `todo.quinten.tech`. Zoals hieronder te zien is, geven enkel de beheer- en webpoorten (`22`, `80` en `443`) `True` terug, terwijl de achterliggende applicatie- en databasepoorten (`3000`, `3001`, `3306` en `5230`) van buitenaf volledig gesloten blijven (`False`)[cite: 4]:

![Firewall en poortcontrole via Test-NetConnection](img/OpenPoortenBewijs.png)

---

## 2026-11-30: Versleutelde back-ups geautomatiseerd, restore getest, CI/CD opgezet en HSTS verhoogd

### Doel

Een geautomatiseerde, versleutelde back-upstrategie opzetten met een bewezen hersteltest, een CI/CD-pipeline bouwen via GitHub Actions en HSTS op productiewaarde zetten.

### Uitgevoerde stappen

1. **Versleutelde back-ups & cronjob:**
   - `scripts/backup.sh` en `scripts/restore.sh` geconfigureerd: het back-upscript maakt een MySQL-dump van `todo-db` en een consistent archief van de SQLite-volumes (`vaultwarden_data`, `uptime_kuma_data`, `memos_data`), versleutelt het archief symmetrisch met GPG (AES-256) via `/root/.backup_passphrase` (buiten Git) en verwijdert back-ups ouder dan 7 dagen uit `/opt/backups` (bestandsrechten `600` voor `root`).
   - Ik heb de back-up geautomatiseerd via een cronjob onder `root` (`sudo crontab -e`) zodat die elke nacht om **03:30** draait, bewust buiten het omschakelvenster van zomer- en winteruur (02:00–03:00), met uitvoer en foutmeldingen gelogd naar `/var/log/devops-backup.log`:

     ```cron
     30 3 * * * /home/quinten/devOps_eindproject/scripts/backup.sh >> /var/log/devops-backup.log 2>&1
     ```

1. **Restore-test uitgevoerd:**
   - Een testnotitie aangemaakt in Memos, een eerdere versleutelde back-up teruggezet met `scripts/restore.sh` en gecontroleerd dat de testnotitie verdwenen was en alle volumes en de database in hun vorige staat hersteld waren.
1. **CI/CD-pipeline (`.github/workflows/deploy.yml`):**
   - **CI (`Validate & Build`):** controleert bash-syntax (`bash -n`), valideert alle `docker-compose.yml`-bestanden met tijdelijke dummy-`.env`-bestanden en test de builds van `statische-site` en `todo-app`.
   - **CD (`Deploy to Azure VM`):** verbindt na een geslaagde build via SSH met de VM (`VPS_HOST`, `VPS_USER`, `VPS_SSH_KEY`), haalt de exacte commit op, werkt alle stacks bij met `docker compose up -d --build --remove-orphans`, voert een rooktest uit op `https://docs.quinten.tech` (verwacht HTTP `200`) en ruimt oude Docker-images op.
1. **HSTS verhoogd & documentatie bijgewerkt:**
   - Nu HTTPS stabiel draait, `stsSeconds` in `apps/traefik/dynamic/services.yml` verhoogd van `300` naar `31536000` (1 jaar) en de documentatiepagina (`docs.quinten.tech`) bijgewerkt via de nieuwe CI/CD-pipeline.

### Probleem en oplossing

- **Probleem 1:** De eerste deployment in GitHub Actions faalde met `ssh.ParsePrivateKey: ssh: this private key is passphrase protected`.
- **Oorzaak:** Mijn persoonlijke SSH-sleutel (`azure_vps`) heeft een passphrase, waardoor de SSH-action in CI er niet mee kon inloggen.
- **Oplossing:** Een aparte passphrase-vrije Ed25519 deploy-key (`github_deploy_key`) gegenereerd specifiek voor GitHub Actions, de publieke sleutel toegevoegd aan `~/.ssh/authorized_keys` op de VM en de private sleutel opgeslagen in het GitHub-secret `VPS_SSH_KEY`.
- **Probleem 2:** `ssh-copy-id -i ~/.ssh/github_deploy_key.pub` gaf `Permission denied (publickey)`.
- **Oorzaak:** `ssh-copy-id` probeerde met de nieuwe, nog onbekende sleutel in te loggen in plaats van met de bestaande `azure_vps`-sleutel.
- **Oplossing:** De publieke sleutel via `ssh -i ~/.ssh/azure_vps` rechtstreeks naar `~/.ssh/authorized_keys` op de server gepiped.

### Beveiligingsmaatregelen

- Back-ups zijn versleuteld met AES-256 (GPG) en enkel leesbaar voor `root`.
- Aparte SSH deploy-key voor GitHub Actions zodat mijn persoonlijke sleutel niet in GitHub Secrets hoeft te staan en de deploy-key afzonderlijk ingetrokken kan worden.
- HSTS (`Strict-Transport-Security`) ingesteld op 1 jaar (`31536000` seconden).

### Resultaat

Back-ups draaien elke nacht automatisch, het herstelproces is aangetoond, elke push naar `main` wordt automatisch gevalideerd en uitgerold naar `quinten.tech`, en het hele project is compleet en klaar voor de verdediging.

### Resultaat

Back-ups draaien elke nacht automatisch, het herstelproces is aangetoond, elke push naar `main` wordt automatisch gevalideerd en uitgerold naar `quinten.tech`, en het hele project is compleet en klaar voor de verdediging.

#### Bewijs van de restore-test (`scripts/restore.sh`)

1. **Situatie vóór de restore:** In Memos (`notes.quinten.tech`) maakte ik op 30 november om 14:20 een nieuwe testnotitie aan met de tekst \_"Testen of het restore script voor backups werkt.:

   ![Testnotitie aangemaakt vóór de restore](img/NotesAppVoorRestoreTest.png)

2. **Situatie na de restore:** Vervolgens zette ik met `scripts/restore.sh` een eerdere versleutelde back-up terug. Na het herstarten van de containers was de testnotitie verdwenen (_"No matching memos"_), wat aantoont dat de SQLite-volumes en de MySQL-database betrouwbaar naar een eerder herstelpunt teruggezet kunnen worden[cite: 6]:

   ![Status na uitvoeren van restore.sh: testnotitie verdwenen, oudere staat hersteld](img/NotesAPPNaRestoreTest.png)

---

## 2026-12-02: Offsite back-ups naar Azure Blob Storage en monitoring via Uptime Kuma

### Doel

De back-upstrategie uitbreiden met een geografisch gescheiden offsite kopie in Azure Blob Storage, zodat de data ook behouden blijft als de VM of de lokale schijf verloren gaat, en een push-monitor opzetten die waarschuwt wanneer de nachtelijke back-up uitblijft.

### Uitgevoerde stappen

1. **Azure Storage Account & Lifecycle Policy opgezet:**
   - Via Azure Cloud Shell een aparte resourcegroep (`rg-devops-backup`) en storage account (`devopsbackup32267592`) aangemaakt in de regio `switzerlandnorth` (gescheiden van de VM in `belgiumcentral`), met een private container `backups`, minimale TLS-versie 1.2 en zonder publieke toegang.
   - Een Lifecycle Management Policy gekoppeld die blobs met prefix `devops_backup_` automatisch na 30 dagen verwijdert (`daysAfterModificationGreaterThan: 30`), terwijl lokale back-ups op de VM na 7 dagen worden opgeruimd.
2. **Write-only SAS-token & VM-configuratie:**
   - Een container-specifiek SAS-token gegenereerd met uitsluitend `create`- en `write`-rechten (`--permissions cw`, HTTPS-only, geldig tot 1 maart 2027).
   - De URL en het SAS-token op de VM opgeslagen in `/root/.backup_offsite` met rechten `600` (`-rw-------`), buiten de Git-repository.
3. **Back-upscript uitgebreid (`scripts/backup.sh`):**
   - Na het versleutelen met GPG (AES-256) en de lokale integriteitscontrole berekent het script nu een MD5-checksum en uploadt het bestand via `curl` (met configuratie via `stdin`) naar Azure Blob Storage. Bij elke andere HTTP-status dan `201 Created` faalt het script zichtbaar.
   - Wijziging gepusht naar `main` en via de CI/CD-pipeline uitgerold naar de server.
4. **Push-monitoring in Uptime Kuma ingericht:**
   - In Uptime Kuma (`status.quinten.tech`) een Push-monitor (_Nachtelijke back-up_) aangemaakt met een heartbeat-interval van `93600` seconden (26 uur) en gekoppeld aan e-mailnotificaties.
   - `KUMA_PUSH_URL` toegevoegd aan `/root/.backup_offsite`, zodat `scripts/backup.sh` na een volledig geslaagde run een heartbeat stuurt.

### Probleem en oplossing

- **Probleem 1:** Het aanmaken van het storage account in `westeurope` en `northeurope` werd geweigerd met `RequestDisallowedByAzure`.
- **Oorzaak:** Azure for Students beperkt deployments tot een vaste lijst toegestane regio's op de subscription.
- **Oplossing:** Met `az policy assignment list` de toegestane regio's opgevraagd (`denmarkeast`, `switzerlandnorth`, `belgiumcentral`, `spaincentral`, `austriaeast`) en gekozen voor `switzerlandnorth` zodat de back-ups in een andere regio staan dan de VM.
- **Probleem 2:** De eerste test-curl naar de Uptime Kuma push-URL gaf HTTP `404`.
- **Oorzaak:** De URL was gekopieerd vóórdat de nieuwe monitor in Uptime Kuma op _Save_ stond, waardoor het token nog niet actief was.
- **Oplossing:** De monitor opgeslagen in Uptime Kuma en het heartbeat-interval op 26 uur gezet, waarna de push `{"ok":true}` teruggaf.

### Beveiligingsmaatregelen

- **Write-only SAS-token (`cw`):** de VM kan enkel nieuwe back-upbestanden aanmaken en schrijven, maar bestaande back-ups in Azure niet lezen, overschrijven of verwijderen. Zelfs als de VM wordt gecompromitteerd, blijven eerdere offsite back-ups intact.
- **End-to-end versleuteling & integriteit:** bestanden verlaten de VM pas nadat ze lokaal met AES-256 (GPG) zijn versleuteld; Azure controleert tijdens de upload de meegestuurde `Content-MD5`-header.
- **Geen secrets in proceslijst of Git:** `curl -K -` leest de SAS-URL via `stdin` zodat het token niet zichtbaar is via `ps`, en `/root/.backup_offsite` staat met `chmod 600` enkel onder `root`.
- **Beperkingen (voor disaster recovery):** zowel de VM als de offsite opslag vallen onder hetzelfde Azure-studentenabonnement (wel in aparte resourcegroepen en regio's), en de GPG-passphrase staat extern opgeslagen buiten de VM en Git. Vóór de verdediging wordt daarom ook nog een lokale kopie op de laptop bewaard.

### Resultaat

De nachtelijke back-up wordt nu automatisch versleuteld geüpload naar Azure Blob Storage in `switzerlandnorth`, na 30 dagen automatisch opgeschoond en bewaakt via Uptime Kuma.

#### Bewijs van upload en SHA-256 integriteitscontrole

Na het handmatig draaien van `sudo ~/devOps_eindproject/scripts/backup.sh` verscheen `devops_backup_2026-12-02_12-37-19.tar.gz.gpg` (394.954 bytes) in Azure Blob Storage. Na download via een tijdelijk read-only SAS-token bleken de SHA-256 checksums van het lokale en het gedownloade bestand identiek en was het archief volledig te ontsleutelen:

```text
f017d3adc706673fc12143fcced1f02bb42294bd6b19f73cfce3be7ebfa589e6  /opt/backups/devops_backup_2026-12-02_12-37-19.tar.gz.gpg
f017d3adc706673fc12143fcced1f02bb42294bd6b19f73cfce3be7ebfa589e6  /tmp/offsite_test.gpg
gpg: AES256.CFB encrypted data
gpg: encrypted with 1 passphrase
./
./vaultwarden_data.tar.gz
./uptime_kuma_data.tar.gz
./memos_data.tar.gz
./todo_db.sql
```
