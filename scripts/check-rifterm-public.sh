#!/usr/bin/env bash
# check-rifterm-public.sh — garde-fou du dépôt PUBLIC rifterm.
#
# Cherche dans les fichiers suivis ET dans tout l'historique git :
#   - des secrets génériques (clés API, tokens, clés privées, JWT) ;
#   - une clé API RIF réelle (rif_…) hors tests/ (les tests utilisent des clés
#     synthétiques) ;
#   - des chemins personnels absolus (/Users/…, /home/…).
# Vérifie aussi que seuls les chemins attendus sont suivis.
#
# Ce script vit dans le dépôt public : ne jamais y recopier un motif propre à
# RIF (tarifs, vault, endpoints admin, dépôt privé). Ces vérifications restent
# dans le dépôt privé (scripts/check-rifterm-safety.sh).
#
# Sortie : 0 = propre, 1 = contenu potentiellement sensible détecté.

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

HITS=0

# Un motif grep -E par ligne.
patterns=(
    'sk-[A-Za-z0-9_-]{20,}'                              # clé type OpenAI/Anthropic
    'gh[pousr]_[A-Za-z0-9]{20,}'                         # token GitHub classique
    'github_pat_[A-Za-z0-9_]{20,}'                       # token GitHub fin
    'AKIA[0-9A-Z]{16}'                                   # clé AWS
    'xox[baprs]-[A-Za-z0-9-]{10,}'                       # token Slack
    '-----BEGIN [A-Z ]*PRIVATE KEY-----'                 # clé privée PEM
    'eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}'  # JWT
    '/Users/[A-Za-z0-9._-]+/'                            # chemin personnel macOS
    '/home/[A-Za-z0-9._-]+/'                             # chemin personnel Linux
)

# Appliqués uniquement hors tests/ (clés factices tolérées là-bas).
patterns_notests=(
    'rif_[A-Za-z0-9_-]{8,}'                              # clé API RIF réelle
)

report() {
    echo -e "  ${RED}HIT${NC}: $1"
}

# 1) Arbre courant (index git = ce qui serait poussé).
for pat in "${patterns[@]}"; do
    while IFS= read -r line; do
        [[ -n $line ]] && { report "arbre courant, motif [$pat] -> $line"; HITS=$((HITS + 1)); }
    done < <(git grep -nE -e "$pat" -- . 2>/dev/null | head -5)
done
for pat in "${patterns_notests[@]}"; do
    while IFS= read -r line; do
        [[ -n $line ]] && { report "arbre courant, motif [$pat] -> $line"; HITS=$((HITS + 1)); }
    done < <(git grep -nE -e "$pat" -- . ':(exclude)tests' 2>/dev/null | head -5)
done

# 2) Historique : tout commit atteignable, tous refs confondus.
for sha in $(git rev-list --all); do
    short=$(git rev-parse --short "$sha")
    for pat in "${patterns[@]}"; do
        while IFS= read -r line; do
            [[ -n $line ]] && { report "historique $short, motif [$pat] -> $line"; HITS=$((HITS + 1)); }
        done < <(git grep -nE -e "$pat" "$sha" -- . 2>/dev/null | head -2)
    done
    for pat in "${patterns_notests[@]}"; do
        while IFS= read -r line; do
            [[ -n $line ]] && { report "historique $short, motif [$pat] -> $line"; HITS=$((HITS + 1)); }
        done < <(git grep -nE -e "$pat" "$sha" -- . ':(exclude)tests' 2>/dev/null | head -2)
    done
done

# 3) Messages de commit.
for pat in "${patterns[@]}"; do
    while IFS= read -r line; do
        [[ -n $line ]] && { report "message de commit, motif [$pat] -> $line"; HITS=$((HITS + 1)); }
    done < <(git log --all --format='%h %s%n%b' | grep -nE -- "$pat" | head -5)
done

# 4) Fichiers suivis hors du périmètre attendu du CLI public.
allowed='^(src/|tests/|scripts/|\.github/|\.gitignore$|LICENSE$|README\.md$|CHANGELOG\.md$|CONTRIBUTING\.md$|SECURITY\.md$|pyproject\.toml$)'
while IFS= read -r stray; do
    [[ -n $stray ]] && { report "fichier hors-scope suivi : $stray"; HITS=$((HITS + 1)); }
done < <(git ls-files | grep -vE -- "$allowed")

echo ""
if ((HITS == 0)); then
    echo -e "${GREEN}SAFE${NC} — aucun secret ni contenu hors-scope détecté dans rifterm (arbre courant + historique)"
    exit 0
else
    echo -e "${RED}unsafe${NC} — $HITS hit(s) : corriger avant tout push public"
    exit 1
fi
