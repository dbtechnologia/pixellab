#!/bin/sh
# Abre uma issue com o resultado da execução do Actions (erro ou conclusão) e fecha a anterior.
# A issue é o resumo que a próxima sessão lê: resultado de cada etapa, links e o fim dos registros
# das etapas que falharam. Variáveis: RESULTADOS ("etapa=resultado ..."), RELEASE, GH_TOKEN e as do Actions.
set -u
REPO=$GITHUB_REPOSITORY
RUN="$GITHUB_SERVER_URL/$REPO/actions/runs/$GITHUB_RUN_ID"
SHA7=$(echo "$GITHUB_SHA" | cut -c1-7)
REF=${GITHUB_REF_NAME:-?}
falhou=""
for r in $RESULTADOS; do
    case "${r#*=}" in failure|cancelled) falhou="$falhou ${r%%=*}" ;; esac
done
if [ -n "$falhou" ]; then estado="ERRO"; else estado="OK"; fi
B=$(mktemp)
{
    echo "**$estado** — $REF @ \`$SHA7\` — [execução $GITHUB_RUN_NUMBER]($RUN)"
    echo
    echo "| Etapa | Resultado |"
    echo "|---|---|"
    for r in $RESULTADOS; do
        case "${r#*=}" in
            success) m="ok" ;; failure) m="**falhou**" ;; skipped) m="não rodou" ;; cancelled) m="cancelada" ;; *) m="${r#*=}" ;;
        esac
        echo "| ${r%%=*} | $m |"
    done
    [ -n "${RELEASE:-}" ] && { echo; echo "Release: $RELEASE"; }
    echo
    echo "### Resumo dos registros"
    for f in $(find logs -name '*.log' 2>/dev/null | sort); do
        n=$(basename "$f" .log)
        ruim=0
        for e in $falhou; do case "$n" in "$e"*|*"$e"*) ruim=1 ;; esac; done
        echo
        echo "<details$( [ $ruim = 1 ] && echo ' open')><summary>$n</summary>"
        echo
        echo '```'
        if [ $ruim = 1 ]; then tail -60 "$f"; else grep -E "OK|ok|sha256|pkg|ERRO|Error|falha|teste:" "$f" | tail -15; fi
        echo '```'
        echo "</details>"
    done
    for s in $(find logs -name '*.status' 2>/dev/null); do echo; echo "$(basename "$s"): $(cat "$s")"; done
} > "$B"
# o corpo da issue tem limite de 65 536 caracteres
head -c 60000 "$B" > "$B.x" && mv "$B.x" "$B"

gh label create actions --repo "$REPO" --color 5319e7 --description "Resultado automático do GitHub Actions" >/dev/null 2>&1 || true
anteriores=$(gh issue list --repo "$REPO" --label actions --state open --json number -q '.[].number' 2>/dev/null || true)
url=$(gh issue create --repo "$REPO" --label actions --title "[Actions] $estado — PixelLab $REF $SHA7" --body-file "$B")
echo "$url"
num=${url##*/}
for n in $anteriores; do
    gh issue close "$n" --repo "$REPO" --comment "Substituída por #$num." >/dev/null 2>&1 || true
done
