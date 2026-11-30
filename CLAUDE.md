# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Static IPFS site for Astroport.ONE — a presentation/showcase page with a live 3D network visualization. No build step, no package manager. The entire frontend lives in a single `index.html`.

## Publishing to IPFS

```bash
# Ajouter récursivement et récupérer le CID racine
ipfs add -r --wrap-with-directory .
# Le dernier CID affiché (sans nom de fichier) est le CID racine
```

Access: `https://ipfs.copylaradio.com/ipfs/<CID>/`

## Architecture de `index.html`

The file is one self-contained HTML page with three logical layers:

1. **CSS** (lines ~8–264) — Two color themes via `body.sp` class (CYBER = cyan `#00f5ff`, SOLAR = green `#7fd67f`). No external stylesheet.

2. **HTML structure** (lines ~265–444) — Sections: `#hero` (canvas), `#network`, `#dragons`, `#zen`, `#commons`, `#media` (dynamic grid), plus a modal `#mmModal` for media playback.

3. **JavaScript** (lines ~446–766) — Three.js globe with 12 mock nodes, orbiting "dragon" service dots, particle flows on links, raycaster for hover tooltip and click→side panel. All node data (hostnames, services, health) is hardcoded static arrays — this is demo data, not live.

## Navigation commune (4 pages : index, architecture, capitaine, install)

Le menu `<nav>` est **dupliqué à l'identique** dans les quatre pages (pas de build, pas d'include) : ACCUEIL · ARCHITECTURE · GUIDE CAPITAINE · NOUS RECRUTONS · CARTE (map.astroport.one) · GITHUB (papiche/astroportd), la page courante porte `class="on"`. Toute nouvelle page ou tout nouveau lien doit être reporté dans les quatre fichiers, ainsi que le pied de page (même liste de liens). Les ancres internes d'une page sont dans la barre `.subnav` (collante, sous le menu) ; `capitaine.html` garde sa barre d'étapes numérotées. Le menu hamburger s'active sous 1040 px (6 liens + CYBER/SOLAR + LIVE sur l'accueil). Le thème CYBER/SOLAR est mémorisé dans `localStorage` (`uplanet.theme`) et suit d'une page à l'autre.

## `architecture.html`

Page statique annexe (même charte CYBER/SOLAR que `install.html`) qui décrit l'architecture d'**astroportd** : section « un seul programme » (modules des crates, ce qui a disparu : strfry, Kubo, gcli, UPassport, scripts bash), clefs dérivées d'un secret (Y-Level, MULTIPASS isolé par constellation, partage 2-sur-3), scène p5.js (`libs/p5.min.js`, v1.9.4 embarquée, pas de CDN) avec cinq plans empilés (réseau, identités, Nostr, tunnels, économie) et une horloge 4D, SVG isométrique de la grille UMAP/SECTOR/REGION (bail géographique), frise de 9 jours, économie « la monnaie qui circule » (SVG animé `#svg-eco` en SMIL — pièces Ẑ et billet Ğ1 en `animateMotion`, départs négatifs, mis en pause si `prefers-reduced-motion` — : 1 Ẑ = 0,1 Ğ1 dans toutes les UPlanet, adossement Ğ1 maître, MULTIPASS qui paie la place chaque semaine (3×PAF puis 3×1/3), UPlanet de collectif/commerçant avec portefeuilles offerts et Ğ1Billets, six cartes « ce que vous y gagnez », tableau ORIGIN / Â / autres : seules ORIGIN et Â hébergent le uCloud ; les autres sont des caisses, avec ou sans domaine d'accès) et entrée ORIGIN → ẐEN par parrainage : la station **reste ORIGIN** et ajoute le plan à côté. Ne jamais écrire « 1 Ẑen = 1 € » (le taux est le même partout). Les stations de la scène sont fictives ; les durées (nuit de 20h12 solaire, clôture hebdomadaire du lundi avec rattrapage de 5 semaines, balise muette retirée après 8 jours, bail géographique repris après 36 h, balayage RÊVE de 30 min) viennent de `src/solar_cron.rs`, `src/beacon.rs`, `src/geo_lease.rs` et `src/serve/tasks.rs` : à mettre à jour si ces valeurs changent. « Astroport.ONE » reste le nom de marque ; le logiciel est astroportd.

## `capitaine.html`

Guide pas à pas pour les Capitaines d'une station **astroportd** (un seul programme) : principe, liste à cocher, ports de la box (80, 443 TCP+UDP, 4101), HTTPS automatique + service systemd + compte Capitaine sur `/welcome` (avec l'option « derrière un proxy existant » sur `127.0.0.1:8090`), uCloud intégré (WebDAV/CardDAV/CalDAV sur `/dav/`, à la place de NextCloud), PAF (`--weekly-costs`, `--weekly-rent` en centimes de Ẑen ; « 1 Ẑ = 1 € de facture remboursée » quand la dépense sert les activités et la charte de l'UPlanet, jamais « 1 Ẑen = 1 € » comme parité), mode LIVE, et étape 8 **Monnaies** (`#monnaies`) : la station reste ORIGIN et ajoute des UPlanet Ẑen (rejoindre par jeton, prendre la barre, parrainer, candidate), tableau ORIGIN / Â / caisses, portefeuilles offerts, Ğ1Billets, payeur de l'espace, avec liens vers les modes d'emploi 21 à 26 de `PAS_A_PAS.html`. Mêmes conventions que `install.html` (charte CYBER/SOLAR, aucune dépendance externe hors les libs UPlanet chargées par `document.write` comme dans `index.html`). L'étape 4 D teste une station depuis le navigateur (HTTPS, relai `wss://`, `GET /api/v1/register` ouvert à toute origine). Le panneau LIVE lit les balises kind 30850 via `UPlanetHeartbox` (places `capacity:multipass_*` et `register:open`, logiciel `software`, énergie dans le contenu `hardware.energy` / `hardware.solar`). L'énergie d'une station astroportd vient du plugin système `energy` (dépôt `papiche/astroportd-plugins`). Les captures `img/npm-*.jpg` ne sont plus utilisées.

## `install.html` (« Nous recrutons »)

Profils (gamer, développeur, **commerçant/association** : sa monnaie à côté d'ORIGIN, portefeuilles offerts, Ğ1Billets ; Mac), calcul réel d'un PC RTX 3090 (base : 1 Ẑ = 1 € de facture remboursée), académie (26 modes d'emploi), installation en 3 étapes (la station démarre et reste en ORIGIN ; `--join JETON` si parrainée ; « Ma station est candidate »). Les listes `.step-card ul li` ne sont pas en flex : un `<strong>` y deviendrait une colonne.

## `media.json` — critical for IPFS

IPFS has no server-side directory listing. The media section (`index.html:745–763`) tries `media.json` first; if absent, it falls back to parsing nginx autoindex HTML (fails on IPFS).

**Update `media.json` whenever files are added to `pdf/` or `video/`.**

```json
[
  { "url": "video/filename.mp4", "type": "video", "title": "DISPLAYED TITLE" },
  { "url": "pdf/filename.pdf",   "type": "pdf",   "title": "DISPLAYED TITLE" }
]
```
Supported types: `"video"` (mp4, webm, ogg, mov), `"pdf"`.

Title is displayed as-is in uppercase monospace; the fallback scanDir auto-generates titles by stripping extension and replacing `_-+` with spaces.

## `microledger.me.sh`

Script de publication : `ipfs add` du répertoire → met à jour `.chain` → git commit/push → DNSLink OVH upsert (`_dnslink.astroport.one` + `_dnslink.www.astroport.one`) → SSL auto via acme.sh + OVH DNS challenge.

L'A record `astroport.one` est **statique** (IP de la gateway publique `ipfs.copylaradio.com`). NPM sur la gateway proxifie `astroport.one:443` → `127.0.0.1:8080` (Kubo) avec `proxy_set_header Host $host` pour activer la résolution DNSLink. Le contenu est mis à jour uniquement via le TXT `_dnslink`.
