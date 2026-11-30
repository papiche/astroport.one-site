#!/bin/bash
################################################################################
# Author: Fred (support@qo-op.com)
# Version: 0.1
# License: AGPL-3.0 (https://choosealicense.com/licenses/agpl-3.0/)
################################################################################
MY_PATH="`dirname \"$0\"`"              # relative
MY_PATH="`( cd \"$MY_PATH\" && pwd )`"  # absolutized and normalized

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
ME_ARGS=(); [[ -z "${OVH_COOP:-}" ]] || ME_ARGS=(--coop "$OVH_COOP")

if [[ -n "$OVH_ME" ]]; then
    echo "## IPFS SITE : ${IPFSME}"
    "$OVH_ME" "${ME_ARGS[@]}" upsert "_dnslink"     "/ipfs/${IPFSME}" astroport.one || true
    "$OVH_ME" "${ME_ARGS[@]}" upsert "_dnslink.www" "/ipfs/${IPFSME}" astroport.one || true
else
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
