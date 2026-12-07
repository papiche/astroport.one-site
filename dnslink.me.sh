#!/bin/bash
################################################################################
# Author: Fred (support@qo-op.com)
# Version: 0.1
# License: AGPL-3.0 (https://choosealicense.com/licenses/agpl-3.0/)
################################################################################
MY_PATH="`dirname \"$0\"`"              # relative
MY_PATH="`( cd \"$MY_PATH\" && pwd )`"  # absolutized and normalized
ZONE="${ZONE:-astroport.one}"                  # zone OVH du site

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    cat <<EOF
Usage: $(basename "$0") [options]

Publie astroport.one/ sur IPFS, met à jour .chain,
et met à jour le DNSLink OVH (_dnslink / _dnslink.www sur astroport.one).

Options:
  -h, --help    Affiche cette aide

Flux:
  1. ipfs add -rwHq ./*          → nouveau CID IPFS
  2. Si CID inchangé             → exit 0 (rien à faire)
  3. Mise à jour .chain + .moats + README.md
  4. DNSLink OVH upsert (_dnslink + _dnslink.www)
  5. SSL auto via acme.sh + OVH DNS challenge

Credentials OVH (par priorité):
  a. Variables ENV: OVH_APP_KEY / OVH_APP_SECRET / OVH_CONSUMER_KEY
  b. plugin dnslink : « ovh-me env » (configuration coopérative, Kind 30800 NOSTR)

Choix de la coopérative (donc de la clef API) :
  - OVH_COOP=NOM l'impose ;
  - sinon le script essaie les clefs de chaque coopérative de la station sur la zone ${ZONE:-astroport.one} :
    seule une clef qui lit cette zone en est propriétaire ; celle dont OVH_ZONE est exactement la zone passe devant ;
  - une seule candidate : choisie seule ; plusieurs : menu dans un terminal, erreur qui les liste sinon.
EOF
    exit 0
fi

echo '
############################################################### ipfs
##    _    ____ _____ ____   ___  ____   ___  ____  _____    ___  _   _ _____
##   / \  / ___|_   _|  _ \ / _ \|  _ \ / _ \|  _ \_   _|  / _ \| \ | | ____|
##  / _ \ \___ \ | | | |_) | | | | |_) | | | | |_) || |   | | | |  \| |  _|
## / ___ \ ___) || | |  _ <| |_| |  __/| |_| |  _ < | |   | |_| | |\  | |___
##/_/   \_\____/ |_| |_| \_\\___/|_|    \___/|_| \_\|_|    \___/|_| \_|_____|
'

MOATS=$(date -u +"%Y%m%d%H%M%S%4N")

OLD=$(cat ${MY_PATH}/.chain 2>/dev/null)
[[ -z ${OLD} ]] \
    && GENESYS=$(ipfs add -rwHq --ignore=.git --ignore-rules-path=.gitignore ${MY_PATH}/* | tail -n 1) \
    && echo ${GENESYS} > ${MY_PATH}/.chain \
    && echo "### - (^‿‿^) - " >> ${MY_PATH}/README.md \
    && echo /ipfs/${GENESYS} >> ${MY_PATH}/README.md \
    && echo "CHAIN BLOC ZERO : ${GENESYS}" \

echo "## TIMESTAMP CHAIN SHIFTING"
cp ${MY_PATH}/.chain \
        ${MY_PATH}/.chain.$(cat ${MY_PATH}/.moats 2>/dev/null || echo "0")

echo "## CLEANING OLD CHAIN FILES"
ls -t ${MY_PATH}/.chain* 2>/dev/null | tail -n +3 | xargs rm -f 2>/dev/null || true

IPFSME=$(ipfs add -rwHq --ignore=.git --ignore-rules-path=.gitignore ${MY_PATH}/* | tail -n 1)

[[ ${IPFSME} == ${OLD} ]] && echo "No change." && exit 0

echo "## CHAIN UPGRADE"
echo ${IPFSME} > ${MY_PATH}/.chain
echo ${MOATS} > ${MY_PATH}/.moats

echo "## README UPGRADE ${OLD}~${IPFSME}"
sed -i "s~${OLD}~${IPFSME}~g" ${MY_PATH}/README.md

# ── DNSLINK OVH (plugin astroportd « dnslink » : commande ovh-me) ────────────
OVH_ME="${OVH_ME:-$(command -v ovh-me 2>/dev/null || true)}"

# Coopérative dont la clef API gère la zone : le nom sur la sortie standard, les explications sur l'erreur standard.
# La clef doit LIRE la zone (appel réel à l'API) : c'est la seule preuve qu'elle en est propriétaire.
pick_coop() {
    local name state i n
    local -a zoned=() usable=() known=() pool=()
    while IFS=$'\t' read -r name state; do
        [[ -n "$name" ]] || continue
        known+=("$name")
        [[ "$state" == "zone "* ]] || continue
        if "$OVH_ME" --coop "$name" list "$ZONE" >/dev/null 2>&1; then
            usable+=("$name")
            [[ "$state" == "zone $ZONE" ]] && zoned+=("$name")
        fi
    done < <("$OVH_ME" coops 2>/dev/null)

    pool=("${zoned[@]}"); [[ ${#pool[@]} -gt 0 ]] || pool=("${usable[@]}")
    case ${#pool[@]} in
        0)  echo "Aucune coopérative de cette station n'a de clef OVH qui lise ${ZONE} (connues : ${known[*]:-aucune}). Renseignez-la : Ma station › Économie › Régie, ou OVH_COOP / OVH_APP_KEY…" >&2
            return 1 ;;
        1)  echo "## COOPÉRATIVE : ${pool[0]} (sa clef gère ${ZONE})" >&2
            echo "${pool[0]}"; return 0 ;;
    esac
    if [[ -t 0 && -t 2 ]]; then
        echo "Plusieurs coopératives ont une clef qui gère ${ZONE} :" >&2
        for i in "${!pool[@]}"; do echo "  $((i + 1))) ${pool[$i]}" >&2; done
        read -r -p "Laquelle utiliser [1-${#pool[@]}] : " n </dev/tty
        if [[ "$n" =~ ^[0-9]+$ ]] && (( n >= 1 && n <= ${#pool[@]} )); then
            echo "${pool[$((n - 1))]}"; return 0
        fi
        echo "Choix invalide." >&2; return 1
    fi
    echo "Plusieurs coopératives gèrent ${ZONE} (${pool[*]}) : précisez OVH_COOP=NOM." >&2
    return 1
}

ME_ARGS=()
if [[ -n "$OVH_ME" ]]; then
    if [[ -z "${OVH_COOP:-}" ]]; then
        OVH_COOP=$(pick_coop) || { echo "SKIP DNSLink : coopérative non choisie"; OVH_ME=""; OVH_COOP=""; NO_COOP=1; }
    fi
    [[ -z "${OVH_COOP:-}" ]] || ME_ARGS=(--coop "$OVH_COOP")
fi

if [[ -n "$OVH_ME" ]]; then
    echo "## IPFS SITE : ${IPFSME}"
    "$OVH_ME" "${ME_ARGS[@]}" upsert "_dnslink"     "/ipfs/${IPFSME}" "$ZONE" || true
    "$OVH_ME" "${ME_ARGS[@]}" upsert "_dnslink.www" "/ipfs/${IPFSME}" "$ZONE" || true
elif [[ -z "${NO_COOP:-}" ]]; then
    echo "SKIP DNSLink: ovh-me introuvable (~/.zen/astroportd-plugins/install-plugins.sh dnslink)"
fi

# ── SSL AUTO (acme.sh + défi DNS OVH) : les identifiants viennent d'ovh-me, jamais d'un argument ──
if [[ -z "${OVH_APP_KEY:-}" && -n "$OVH_ME" ]]; then
    eval "$("$OVH_ME" "${ME_ARGS[@]}" env 2>/dev/null)" || true
fi

if [[ -n "${OVH_APP_KEY:-}" && -n "${OVH_APP_SECRET:-}" && -n "${OVH_CONSUMER_KEY:-}" ]]; then
    ACME="${HOME}/.acme.sh/acme.sh"
    ACME_EMAIL=$(cat "${HOME}/.zen/game/players/.current/.player" 2>/dev/null)
    ACME_EMAIL="${ACME_EMAIL:-support@qo-op.com}"
    if [[ ! -x "$ACME" ]]; then
        echo "## INSTALL acme.sh"
        curl -fsSL https://get.acme.sh | sh -s email="${ACME_EMAIL}" 2>/dev/null
    fi
    if [[ -x "$ACME" ]]; then
        echo "## SSL : astroport.one + www.astroport.one"
        export OVH_AK="$OVH_APP_KEY"
        export OVH_AS="$OVH_APP_SECRET"
        export OVH_CK="$OVH_CONSUMER_KEY"
        "$ACME" --issue --dns dns_ovh \
            -d "astroport.one" -d "www.astroport.one" 2>/dev/null \
            || "$ACME" --renew -d "astroport.one" 2>/dev/null \
            || true
    fi
fi

exit 0
