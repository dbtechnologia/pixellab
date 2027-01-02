#!/bin/sh
# Monta o pacote do PixelLab para o pouOS (formato pkg do FreeBSD, o mesmo do sistema).
# Roda no FreeBSD (o GitHub Actions usa VMs FreeBSD 15.1 e 14.5).
#
#   sh packaging/pouos/montar-pacote.sh pouos64 PASTA_DOS_MODELOS   # pouOS 1.0 64 bits (FreeBSD 15.1, amd64)
#   sh packaging/pouos/montar-pacote.sh pouos32 PASTA_DOS_MODELOS   # pouOS 1.0 32 bits (FreeBSD 14.5, i386)
#
# Saída: dist/pixellab-<versão>-<edição>.pkg
# O pacote leva os modelos de IA, como o PixelLab que vem no pouOS: no banco do pkg do pouOS os modelos
# pertencem ao pacote « pixellab ». As dependências e as versões são as da edição (dependencias-<edição>.txt).
# O conteúdo é Python puro: o pacote vale para qualquer processador da versão do FreeBSD (abi FreeBSD:N:*).
set -e
EDICAO=${1:?uso: montar-pacote.sh pouos64|pouos32 PASTA_DOS_MODELOS}
MODELOS=${2:?informe a pasta dos modelos (scripts/preparar-modelos.py)}
SRC=$(cd "$(dirname "$0")/../.." && pwd)
VERSION=$(sed -n 's/^__version__ = "\(.*\)"/\1/p' "$SRC/pixellab/__init__.py")
PREFIX=/usr/local
case "$EDICAO" in
    pouos64) MAJOR=15; NOME="pouOS 1.0 64 bits (FreeBSD 15.1, amd64)" ;;
    pouos32) MAJOR=14; NOME="pouOS 1.0 32 bits (FreeBSD 14.5, i386)" ;;
    *) echo "edição desconhecida: $EDICAO" >&2; exit 2 ;;
esac
DEPS="$SRC/packaging/pouos/dependencias-$EDICAO.txt"
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT

sh "$SRC/scripts/stage.sh" "$STAGE" "$PREFIX"

# modelos de IA e as licenças deles (mesmos caminhos do pouOS)
M="$STAGE$PREFIX/share/pixellab/models"
D="$STAGE$PREFIX/share/doc/pixellab-ia"
mkdir -p "$M" "$D"
for f in isnet-general-use.onnx u2netp.onnx realesrgan-general-x4v3.onnx text_detection_ppocrv3.onnx lama_fp32.onnx; do
    [ -f "$MODELOS/$f" ] || { echo "modelo ausente: $MODELOS/$f" >&2; exit 1; }
    install -m 644 "$MODELOS/$f" "$M/$f"
done
install -m 644 "$SRC/packaging/models/LICENSES.md" "$D/LICENSES.md"
install -m 644 "$SRC/packaging/models/copyright" "$D/copyright"
gzip -9n -c "$SRC/packaging/models/changelog" > "$D/changelog.gz"
chmod 644 "$D/changelog.gz"

# bytecode já compilado (abre mais rápido e o pkg delete não deixa __pycache__ para trás)
PY=$(command -v python3.12 || command -v python3)
"$PY" -m compileall -q -j 0 -d "$PREFIX/share/pixellab/pixellab" "$STAGE$PREFIX/share/pixellab/pixellab" >/dev/null

PLIST="$STAGE/plist"
(cd "$STAGE$PREFIX" && find . -type f | sed "s|^\./|$PREFIX/|" | LC_ALL=C sort) > "$PLIST"

deps=""
while read -r n v o; do
    case "$n" in ''|'#'*) continue ;; esac
    deps="$deps  \"$n\": { origin: \"$o\", version: \"$v\" },
"
done < "$DEPS"

MAN="$STAGE/+MANIFEST"
cat > "$MAN" <<EOF
name: pixellab
version: "$VERSION"
origin: graphics/pixellab
comment: "Editor de imagens, revelador de fotos, quadro infinito e criador de imagens"
www: "https://github.com/dbtechnologia/pixellab"
maintainer: "pixellab@users.noreply.github.com"
prefix: "$PREFIX"
abi: "FreeBSD:$MAJOR:*"
arch: "freebsd:$MAJOR:*"
licenselogic: "multi"
licenses: [ "MIT", "APACHE20", "BSD3CLAUSE" ]
categories: [ "graphics", "python" ]
annotations: {
  pouos_edicao: "$EDICAO"
}
desc: <<EOD
PixelLab $VERSION para o $NOME: edição em camadas, revelação não destrutiva de
fotos, quadro infinito, criação de imagens a partir de texto e ferramentas de IA
locais (remover fundo, textos, logomarcas e objetos, super resolução, vetorizar),
sem internet. Inclui os modelos de IA (IS-Net, U2-Net-p, Real-ESRGAN, PP-OCRv3 e
LaMa; licenças em $PREFIX/share/doc/pixellab-ia).
EOD
deps: {
$deps}
messages: [ { message: <<EOD
PixelLab $VERSION instalado para o $NOME, com os modelos de IA.
Abra pelo menu de aplicativos (Gráficos) ou rode: pixellab
EOD
} ]
scripts: {
  post-install: <<EOD
update-desktop-database -q $PREFIX/share/applications >/dev/null 2>&1 || true
update-mime-database $PREFIX/share/mime >/dev/null 2>&1 || true
gtk-update-icon-cache -q -t -f $PREFIX/share/icons/hicolor >/dev/null 2>&1 || true
EOD
  post-deinstall: <<EOD
find $PREFIX/share/pixellab -type d -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null || true
find $PREFIX/share/pixellab -depth -type d -empty -exec rmdir {} \\; 2>/dev/null || true
update-desktop-database -q $PREFIX/share/applications >/dev/null 2>&1 || true
update-mime-database $PREFIX/share/mime >/dev/null 2>&1 || true
EOD
}
EOF

mkdir -p "$SRC/dist"
OUT=$(mktemp -d)
pkg create -M "$MAN" -r "$STAGE" -p "$PLIST" -o "$OUT"
mv "$OUT"/pixellab-"$VERSION".pkg "$SRC/dist/pixellab-$VERSION-$EDICAO.pkg"
rmdir "$OUT"
echo "$SRC/dist/pixellab-$VERSION-$EDICAO.pkg"
