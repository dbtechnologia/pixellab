#!/bin/sh
# Roda DENTRO da VM FreeBSD do GitHub Actions (15.1 para o pouos64, 14.5 para o pouos32):
# monta o pacote da edição, instala com o pkg e testa a cópia INSTALADA, como no pouOS.
#   sh packaging/pouos/testar-na-vm.sh pouos64|pouos32
# Sempre termina com 0 para a VM devolver os arquivos; o resultado fica em logs/pouos-<edição>.status
ED=${1:?edição}
SRC=$(cd "$(dirname "$0")/../.." && pwd)
mkdir -p "$SRC/logs"
LOG="$SRC/logs/pouos-$ED.log"
(
    set -e
    cd "$SRC"
    etapa() { echo; echo "==> $*"; }
    etapa "Sistema"; freebsd-version -ku; uname -m; pkg -v; python3.12 --version
    etapa "Montar o pacote"; sh packaging/pouos/montar-pacote.sh "$ED" "$SRC/modelos-baixados"
    PKGF=$(ls dist/pixellab-*-"$ED".pkg)
    pkg info -F "$PKGF" | sed -n '1,16p'
    pkg query -F "$PKGF" 'abi=%q deps=%dn' | head -3
    etapa "Instalar com o instalador do pouOS"; sh packaging/pouos/instalar-pouos.sh "$SRC/$PKGF"
    pkg info pixellab | head -5
    etapa "Reinstalar a mesma versão (atualização)"; sh packaging/pouos/instalar-pouos.sh "$SRC/$PKGF"
    pkg check -s pixellab
    etapa "Lançador e linha de comando (de dentro da pasta do código: deve abrir a cópia instalada)"
    if pixellab --cli modelos | grep "Pastas procuradas" | grep -q "$SRC/models"; then
        echo "ERRO: o lançador abriu a cópia da pasta atual em vez da instalada"; exit 1
    fi
    pixellab --version
    pixellab --cli info
    pixellab --cli formatos
    pixellab --cli modelos
    etapa "Testes da cópia instalada (PYTHONPATH=/usr/local/share/pixellab)"
    rm -rf /tmp/t && mkdir -p /tmp/t && cp -R tests /tmp/t/
    export PYTHONPATH=/usr/local/share/pixellab QT_QPA_PLATFORM=offscreen
    cd /tmp                       # fora da pasta do código: testa só a cópia instalada
    python3.12 -X faulthandler /tmp/t/tests/test_core.py
    python3.12 -X faulthandler /tmp/t/tests/test_formats.py
    python3.12 -X faulthandler /tmp/t/tests/test_gui.py "$SRC/logs/capturas-$ED"
    etapa "IA de ponta a ponta pela linha de comando"
    python3.12 -c "import sys; sys.path.insert(0, '/usr/local/share/pixellab')
from pixellab.core import generate, imaging
imaging.save_image(generate.generate_local('campo de flores na primavera', 'photo', (800, 533)), '/tmp/t/foto.jpg')"
    pixellab --cli remover-fundo /tmp/t/foto.jpg -o /tmp/t/recorte.png
    pixellab --cli remover-texto /tmp/plt/texto.png -o /tmp/t/sem-texto.jpg 2>/dev/null || pixellab --cli remover-texto /tmp/t/foto.jpg -o /tmp/t/sem-texto.jpg
    pixellab --cli ampliar /tmp/t/foto.jpg --fator 2 -o /tmp/t/ampliada.jpg
    pixellab --cli converter /tmp/plt/camadas.psd --formato ora -o /tmp/t/camadas.ora
    pixellab --cli vetorizar /tmp/t/foto.jpg -o /tmp/t/foto.svg
    ls -la /tmp/t
    etapa "Remover e conferir que não sobra nada"
    pkg delete -y pixellab
    [ ! -e /usr/local/bin/pixellab ] && [ ! -d /usr/local/share/pixellab/pixellab ]
    pkg add "$SRC/$PKGF" >/dev/null
    etapa "OK: $ED"
) > "$LOG" 2>&1
st=$?
echo "$st" > "$SRC/logs/pouos-$ED.status"
tail -60 "$LOG"
exit 0
