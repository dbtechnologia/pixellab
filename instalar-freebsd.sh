#!/bin/sh
# Instala o PixelLab no FreeBSD (14 ou 15, i386 ou amd64) a partir do pacote .pkg.
#   sudo sh instalar-freebsd.sh [pixellab-1.0.0.pkg]
set -e
PKGFILE="${1:-$(dirname "$0")/pixellab-1.0.0.pkg}"
if [ "$(id -u)" != 0 ]; then
    echo "Rode como root: sudo sh $0" >&2; exit 1
fi
[ -f "$PKGFILE" ] || { echo "Pacote não encontrado: $PKGFILE" >&2; exit 1; }
FLAVOR=$(tar -xOf "$PKGFILE" +MANIFEST 2>/dev/null | sed -n 's/.*"flavor": "\(py[0-9]*\)".*/\1/p')
FLAVOR=${FLAVOR:-py312}
echo "==> Instalando dependências ($FLAVOR)"
env ASSUME_ALWAYS_YES=yes pkg bootstrap -q >/dev/null 2>&1 || true
pkg install -y "$FLAVOR-qt5-pyqt" "$FLAVOR-numpy" "$FLAVOR-pillow"
pkg install -y desktop-file-utils shared-mime-info >/dev/null 2>&1 || true
echo "==> Instalando o PixelLab"
pkg add "$PKGFILE"
echo "Pronto. Abra o PixelLab pelo menu de aplicativos ou rode: pixellab"
