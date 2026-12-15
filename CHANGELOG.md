# Changelog

Tous les changements notables de rifterm sont documentés ici.
Format : [Keep a Changelog](https://keepachangelog.com/fr/1.1.0/) — versions
[SemVer](https://semver.org/lang/fr/).

## [Non publié]

### Ajouté

- CI : job `safety` (garde-fou de contenu public, scan Gitleaks de tout
  l'historique) et job `package` (build sdist + wheel, contrôle du contenu des
  archives, installation et démarrage du CLI dans un venv propre).
- `scripts/check-rifterm-public.sh` : détection des secrets génériques, des
  clés API RIF réelles hors tests et des chemins personnels, dans l'arbre
  courant comme dans l'historique, plus contrôle des fichiers suivis.
- `.gitignore` couvre `.env`, `.env.*`, `*.pem` et `*.key`.

## [0.3.2] — 2026-11-27

### Corrigé

- L'URL de base par défaut passe à `https://lerif.app` : le domaine
  `lerif.ca` répond 301, ce qui faisait échouer **toutes** les commandes de la
  0.3.1 avec `Appel API échoué (HTTP 301).`
- Le client HTTP suit les redirections (`follow_redirects=True`) : un futur
  changement de domaine ne cassera plus le CLI.
- Le message d'erreur 403 renvoie vers `https://lerif.app/rifterm`.

### Documentation

- README : rifterm présenté comme le CLI officiel (MIT) de lerif.app — le
  produit Rif, lien `https://lerif.app/rifterm`, contexte pour les nouveaux
  venus, et `RIFTERM_API_URL` documenté avec le bon défaut.
- `Homepage` de `pyproject.toml` sur `https://lerif.app/rifterm`.

## [0.3.1] — 2026-11-18

### Sécurité

- La clé API est créée directement en `0600` : plus de fenêtre lisible entre
  l'écriture du fichier et le `chmod`.
- `rifterm login --stdin` lit la clé sur l'entrée standard, sans la laisser dans
  l'historique shell ni dans `ps`.
- `RIFTERM_API_URL` refuse `http://` hors localhost — la clé ne peut plus partir
  en clair vers un hôte détourné.
- Le charset de la clé est validé avant écriture (une clé contenant un guillemet
  ne peut plus casser le TOML).
- CI : permissions du workflow limitées à `contents: read`.

## [0.3.0] — 2026-11-18

### Ajouté

- `rifterm mcp` — serveur MCP (stdio) exposant `heat`, `pepites` et `report`
  aux agents IA compatibles (Claude, Codex, Cursor). Extra optionnel :
  `pip install 'rifterm[mcp]'`.

## [0.2.0] — 2026-11-17

### Ajouté

- `rifterm report` — agrégat côté CLI de `heat` et `pepites`, avec lecture
  normale, `--json` et export `--out report.md` / `--out report.json`.

### Note

- L'endpoint serveur `/cli/report` n'est pas encore branché; la commande
  appelle pour l'instant `/cli/heat` + `/cli/pepites`.

## [0.1.0] — 2026-09-14

Première version fonctionnelle du CLI — données Heat Index et pépites
depuis l'API RIF.

### Ajouté

- `rifterm login <clé>` — sauvegarde de la clé API RIF (config locale,
  permissions 600).
- `rifterm heat` — Heat Index quotidien : score global + tickers les plus
  chauds, rendu riche en terminal.
- `rifterm pepites` — pépites récentes : ticker, score, heat, signaux.
- `rifterm status` — validité de la clé + quota quotidien restant.
- `--json` (global ou par commande) — sortie JSON brute pour scripts et
  pipes, `--days N` (1–30), `--no-cache`.
- Cache local TTL 5 min par endpoint — économise le quota de 1000 appels/jour.

[0.3.2]: https://github.com/soloofboom/rifterm/releases/tag/v0.3.2
[0.3.1]: https://github.com/soloofboom/rifterm/releases/tag/v0.3.1
[0.3.0]: https://github.com/soloofboom/rifterm/releases/tag/v0.3.0
[0.2.0]: https://github.com/soloofboom/rifterm/releases/tag/v0.2.0
[0.1.0]: https://github.com/soloofboom/rifterm/releases/tag/v0.1.0
