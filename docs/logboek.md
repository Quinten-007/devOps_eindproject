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

### Volgende stappen

- extra 4 services kiezen
- VPS en domein kiezen
- Server beveiligen (SSH-keys, firewall, Fail2ban, automatische updates)
- Reverse proxy met HTTPS opzetten en de overige diensten toevoegen
