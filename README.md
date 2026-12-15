# rifterm

> Le marché, dans votre terminal.

**rifterm est le CLI officiel (MIT) de [Rif](https://lerif.app)** — le produit
d'analyse de marché disponible sur <https://lerif.app>. Le CLI interroge l'API
Rif et affiche dans le terminal le Heat Index quotidien, les pépites récentes
et un rapport agrégé (lecture humaine, `--json` pour les scripts, export
Markdown ou JSON).

Pour qui arrive : Rif est un service d'analyse de marché ; ses données
(scores, pépites, rapports) sont réservées aux abonnés PRO+, qui créent leur
clé API depuis <https://lerif.app/rifterm>. Le CLI, lui, est gratuit, open
source et sous licence MIT : installe-le, lis-le, forke-le — une clé PRO+ est
la seule chose nécessaire pour obtenir des données.

**Statut : v0.3.** Disponible sur PyPI :

```bash
pipx install rifterm
```

## Utilisation

```text
rifterm login <clé>    Sauvegarde ta clé API RIF (format rif_…)
rifterm heat           Heat Index quotidien — score global + tickers
rifterm pepites        Pépites récentes — ticker, score, heat, signaux
rifterm report         Agrégat heat + pépites — lecture ou export
rifterm status         État de ta clé + quota quotidien
rifterm mcp            Serveur MCP (stdio) pour les agents IA
```

> `rifterm login --stdin` lit la clé sur l'entrée standard : elle ne reste ni
> dans l'historique shell ni dans `ps`.

Options utiles (sur `heat`, `pepites` et `report`) :

- `--days N` — fenêtre en jours (1–30, défaut 1)
- `--no-cache` — force l'appel API en ignorant le cache local (TTL 5 min)
- `--json` — sortie JSON brute, sans styles ni emoji (global ou par commande)
- `--out report.md` / `--out report.json` — export fichier pour `report`

Exemples :

```bash
rifterm heat                 # tableau riche dans le terminal
rifterm heat --json | jq '.data[0]'
rifterm pepites --days 3 --json
rifterm report --days 2 --out report.md
```

> `report` n'appelle pas encore un endpoint serveur `/cli/report` : celui-ci
> n'est pas branché. La commande agrège pour l'instant côté CLI
> `/cli/heat` + `/cli/pepites`; ça devra évoluer quand l'endpoint existera.

## Intégration IA (MCP)

`rifterm mcp` démarre un serveur [MCP](https://modelcontextprotocol.io) en
stdio qui expose `heat`, `pepites` et `report` aux agents compatibles :
Claude Code/Desktop, Codex, Cursor, Zed, etc.

```bash
pipx install 'rifterm[mcp]'
claude mcp add rifterm -- rifterm mcp
```

Le serveur tourne sur ta machine, lit la même clé que le CLI et réutilise son
cache. Aucune clé tierce n'est stockée et aucun LLM n'est embarqué : l'agent
garde son propre modèle et se contente de lire les données RIF.

Les outils `pepites` et `report` renvoient les pépites triées par
`pepite_score` décroissant, comme les tableaux du CLI ; `--json` reste le
payload brut de l'API.

Les données nécessitent une clé API (abonnement PRO+ sur
[lerif.app/rifterm](https://lerif.app/rifterm)). Le CLI lui-même est gratuit et
open source.

Le cache local (5 min, par endpoint + paramètres, dans le dossier de config)
économise ton quota quotidien de 1000 appels ; `--no-cache` pour forcer.

## Développement

```bash
git clone https://github.com/soloofboom/rifterm
cd rifterm
pip install -e ".[dev]"
pytest
ruff check .
ruff format --check .
```

Architecture :

- `src/rifterm/cli.py` — commandes Typer
- `src/rifterm/client.py` — client HTTP (`X-API-Key`, erreurs FR, quotas)
- `src/rifterm/cache.py` — cache TTL local (5 min, quota 1000/jour)
- `src/rifterm/render.py` — rendu rich vs JSON
- `src/rifterm/config.py` — clé API locale (`~/.config/rifterm/config.toml`, 0600)

Variables d'environnement :

- `RIFTERM_API_URL` — URL de base de l'API (défaut : `https://lerif.app`)
- `RIFTERM_CONFIG` — chemin de la config (défaut : `~/.config/rifterm/config.toml`)

## Feuille de route

Un endpoint serveur `/cli/report` reste possible plus tard — suivi dans
l'issue [#3](https://github.com/soloofboom/rifterm/issues/3).

## Licence

[MIT](LICENSE) — forkez, auditez, contribuez.
