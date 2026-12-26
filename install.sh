#!/bin/sh
# Instalador universal do PixelLab (Debian, Ubuntu e FreeBSD — i386 e x86_64).
#
#   sudo ./install.sh              instala dependências e o programa
#   sudo ./install.sh --no-deps    só copia o programa
#   ./install.sh --user            instala só para o usuário atual (~/.local)
#   sudo ./install.sh --ia ARQUIVO  instala os modelos de IA (pixellab-ia_*.deb, .tar ou pasta)
#   sudo ./install.sh --onnx       instala também o ONNX Runtime (x86_64/ARM64, requer internet)
#   sudo ./install.sh --heif       instala pillow-heif (abrir e salvar HEIC/AVIF; requer internet)
set -e
ORIG=$(pwd)            # caminhos relativos dos argumentos (--ia) valem a partir daqui
cd "$(dirname "$0")"

DEPS=1
USER_MODE=0
IA=""
ONNX=0
HEIF=0
while [ $# -gt 0 ]; do
    case "$1" in
        --no-deps) DEPS=0 ;;
        --user) USER_MODE=1; DEPS=0 ;;
        --ia) shift; IA="$1"
              case "$IA" in /*) ;; *) IA="$ORIG/$IA" ;; esac ;;   # caminho absoluto (o desempacotamento muda de pasta)
        --onnx) ONNX=1 ;;
        --heif) HEIF=1 ;;
        -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    esac
    shift
done

OS=$(uname -s)
ARCH=$(uname -m)
echo "==> PixelLab: sistema $OS ($ARCH)"

if [ "$USER_MODE" = 1 ]; then
    PREFIX="$HOME/.local"
elif [ "$OS" = "FreeBSD" ]; then
    PREFIX="${PREFIX:-/usr/local}"
else
    PREFIX="${PREFIX:-/usr/local}"
fi

if [ "$USER_MODE" = 0 ] && [ "$(id -u)" != 0 ]; then
    echo "Execute com sudo (ou use --user para instalar só para você)." >&2
    exit 1
fi

if [ "$DEPS" = 1 ]; then
    echo "==> Instalando dependências"
    if [ "$OS" = "FreeBSD" ]; then
        PYV=$(python3 -c 'import sys; print("%d%d" % sys.version_info[:2])' 2>/dev/null || true)
        if [ -z "$PYV" ]; then
            pkg install -y python3
            PYV=$(python3 -c 'import sys; print("%d%d" % sys.version_info[:2])')
        fi
        pkg install -y opencv || echo "Aviso: OpenCV indisponível; o PixelLab usará alternativas mais lentas." >&2
        pkg install -y "py${PYV}-qt5-pyqt" "py${PYV}-numpy" "py${PYV}-pillow" desktop-file-utils shared-mime-info || {
            echo "Não foi possível instalar as dependências pelo pkg." >&2
            echo "Tente: pkg search qt5-pyqt   (ou instale pelos ports: devel/py-qt5-pyqt)" >&2
            exit 1
        }
    elif command -v apt-get >/dev/null 2>&1; then
        apt-get update
        apt-get install -y python3 python3-pyqt5 python3-numpy python3-pil desktop-file-utils shared-mime-info
        apt-get install -y python3-opencv python3-pyqt5.qtsvg || echo "Aviso: OpenCV indisponível; o PixelLab usará alternativas." >&2
    else
        echo "Gerenciador de pacotes não reconhecido; instale manualmente: PyQt5, numpy e Pillow para Python 3." >&2
    fi
fi

echo "==> Copiando arquivos para $PREFIX"
TMP=$(mktemp -d)
sh scripts/stage.sh "$TMP" "$PREFIX"
mkdir -p "$PREFIX"
cp -R "$TMP$PREFIX/." "$PREFIX/"
(cd "$TMP" && find . -type f | sed 's|^\.||') > "$PREFIX/share/pixellab/MANIFEST"
rm -rf "$TMP"

if [ -n "$IA" ]; then
    echo "==> Instalando modelos de IA de $IA"
    MD="$PREFIX/share/pixellab/models"
    mkdir -p "$MD"
    if [ -d "$IA" ]; then
        cp "$IA"/*.onnx "$MD"/
    else
        T=$(mktemp -d)
        case "$IA" in
            *.deb)   # .deb = arquivo ar com data.tar.* dentro; o tar do GNU não lê ar, o bsdtar (FreeBSD) lê
                if command -v dpkg-deb >/dev/null 2>&1; then
                    dpkg-deb -x "$IA" "$T"
                elif command -v ar >/dev/null 2>&1; then
                    (cd "$T" && ar x "$IA" && tar -xf data.tar.*)
                else
                    (cd "$T" && tar -xf "$IA" && tar -xf data.tar.*)
                fi ;;
            *) (cd "$T" && tar -xf "$IA") ;;
        esac
        find "$T" -name "*.onnx" -exec cp {} "$MD"/ \;
        rm -rf "$T"
    fi
    ls "$MD"
fi
# pacotes Python opcionais: só para você (--user) ou para todos os usuários (instalação com sudo)
pip_opcional() {
    if [ "$USER_MODE" = 1 ]; then
        python3 -m pip install --user "$1" 2>/dev/null || python3 -m pip install --user --break-system-packages "$1"
    else
        python3 -m pip install "$1" 2>/dev/null || python3 -m pip install --break-system-packages "$1"
    fi
}
if [ "$ONNX" = 1 ]; then
    echo "==> Instalando ONNX Runtime (opcional, acelera a IA e ativa o LaMa)"
    pip_opcional onnxruntime || \
        echo "Aviso: ONNX Runtime não disponível para esta arquitetura; a IA continua pelo OpenCV." >&2
fi
if [ "$HEIF" = 1 ]; then
    echo "==> Instalando pillow-heif (HEIC/AVIF)"
    pip_opcional pillow-heif || \
        echo "Aviso: pillow-heif indisponível; HEIC/AVIF continuam abrindo se houver heif-convert (libheif)." >&2
fi

echo "==> Atualizando caches da área de trabalho"
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q "$PREFIX/share/applications" || true
command -v update-mime-database >/dev/null 2>&1 && update-mime-database "$PREFIX/share/mime" >/dev/null 2>&1 || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q -t -f "$PREFIX/share/icons/hicolor" || true

echo
echo "PixelLab instalado! Abra pelo menu de aplicativos (Gráficos) ou digite: pixellab"
case ":$PATH:" in
    *":$PREFIX/bin:"*) ;;
    *) echo "Observação: adicione $PREFIX/bin ao seu PATH." ;;
esac
