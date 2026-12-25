#!/bin/sh
# Instala ou atualiza o PixelLab no pouOS (64 ou 32 bits) a partir do pacote desta pasta.
#   doas sh instalar-pouos.sh          (ou: sudo sh instalar-pouos.sh)
# Escolhe o pacote da edição pela arquitetura, confere o SHA256SUMS quando ele está junto,
# instala as dependências que faltarem e mantém as preferências do usuário.
set -e
DIR=$(cd "$(dirname "$0")" && pwd)
[ "$(id -u)" = 0 ] || { echo "Rode como administrador: doas sh $0" >&2; exit 1; }
case "$(uname -m)" in
    amd64) ED=pouos64 ;;
    i386)  ED=pouos32 ;;
    *) echo "Arquitetura $(uname -m) sem pacote do pouOS." >&2; exit 1 ;;
esac
PKGFILE=${1:-$(ls "$DIR"/pixellab-*-"$ED".pkg 2>/dev/null | sort -V | tail -1)}
[ -f "$PKGFILE" ] || { echo "Pacote da edição $ED não encontrado em $DIR" >&2; exit 1; }
if [ -f "$DIR/SHA256SUMS" ]; then
    want=$(grep " $(basename "$PKGFILE")\$" "$DIR/SHA256SUMS" | cut -d' ' -f1)
    got=$(sha256 -q "$PKGFILE" 2>/dev/null || sha256sum "$PKGFILE" | cut -d' ' -f1)
    [ -z "$want" ] || [ "$want" = "$got" ] || { echo "SHA-256 não confere: $PKGFILE" >&2; exit 1; }
fi
echo "==> PixelLab: $(basename "$PKGFILE")"
faltam=""
for d in $(pkg query -F "$PKGFILE" '%dn'); do
    pkg info -e "$d" || faltam="$faltam $d"
done
if [ -n "$faltam" ]; then
    echo "==> Instalando dependências:$faltam"
    env ASSUME_ALWAYS_YES=yes pkg install -y $faltam
fi
novo=$(pkg query -F "$PKGFILE" '%v')
atual=$(pkg query '%v' pixellab 2>/dev/null || true)
if [ -n "$atual" ] && [ "$(pkg version -t "$novo" "$atual")" != ">" ]; then
    pkg add -f "$PKGFILE"           # mesma versão (ou mais nova já instalada): reinstala
else
    pkg add "$PKGFILE"
fi
echo "Pronto. Abra o PixelLab pelo menu de aplicativos ou rode: pixellab"
