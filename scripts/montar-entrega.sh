#!/bin/sh
# Monta a pasta da entrega (usada pela Release do GitHub): código-fonte, LEIA-ME em 9 línguas,
# instalador do pouOS, notas e SHA256SUMS. Arquivos acima de 1,9 GiB viram pedaços .001, .002…
# com juntadores para Mac (inclusive o Mojave), Linux e Windows.
#   sh scripts/montar-entrega.sh dist
set -e
DIST=${1:-dist}
SRC=$(cd "$(dirname "$0")/.." && pwd)
V=$(sed -n 's/^__version__ = "\(.*\)"/\1/p' "$SRC/pixellab/__init__.py")
mkdir -p "$DIST"

# código-fonte desta versão (sem os arquivos da entrega 1.0.0, marcados em .gitattributes)
(cd "$SRC" && git archive --format=tar --prefix="pixellab-$V/" HEAD) | gzip -9n > "$DIST/pixellab-$V.tar.gz"

sed "s/VERSAO/$V/g" "$SRC/packaging/pouos/LEIA-ME.txt" > "$DIST/LEIA-ME.txt"
install -m 755 "$SRC/packaging/pouos/instalar-pouos.sh" "$DIST/instalar-pouos.sh"

# pedaços < 2 GiB (limite de arquivo da Release) — hoje nenhum arquivo chega perto disso
LIM=${LIMITE:-2040109465}     # 1,9 GiB
PED=${PEDACO:-1900m}
for f in "$DIST"/*; do
    [ -f "$f" ] || continue
    sz=$(wc -c < "$f")
    [ "$sz" -gt "$LIM" ] || continue
    b=$(basename "$f")
    (cd "$DIST" && sha256sum "$b") >> "$DIST/.inteiros"      # soma do arquivo inteiro, para conferir depois de juntar
    split -b "$PED" --numeric-suffixes=1 -a 3 "$f" "$DIST/$b."
    rm "$f"
    cat > "$DIST/juntar-$b.command" <<EOF
#!/bin/sh
# Mac (também no macOS Mojave) e Linux: dê dois cliques ou rode sh juntar-$b.command
cd "\$(dirname "\$0")" && cat $b.[0-9][0-9][0-9] > $b && shasum -a 256 $b
EOF
    cp "$DIST/juntar-$b.command" "$DIST/juntar-$b.sh"
    chmod 755 "$DIST/juntar-$b.command" "$DIST/juntar-$b.sh"
    parts=$(cd "$DIST" && ls "$b".[0-9][0-9][0-9] | tr '\n' '+' | sed 's/+$//')
    printf '@echo off\r\ncd /d "%%~dp0"\r\ncopy /b %s %s\r\n' "$parts" "$b" > "$DIST/juntar-$b.bat"
done

cat > "$DIST/NOTAS.md" <<EOF
## PixelLab $V

| Arquivo | Para |
|---|---|
| \`pixellab-$V-pouos64.pkg\` | pouOS 1.0 64 bits (FreeBSD 15.1, amd64) — com os modelos de IA |
| \`pixellab-$V-pouos32.pkg\` | pouOS 1.0 32 bits (FreeBSD 14.5, i386) — com os modelos de IA |
| \`instalar-pouos.sh\` | instala ou atualiza no pouOS: \`doas sh instalar-pouos.sh\` |
| \`pixellab_${V}_all.deb\` + \`pixellab-ia_${V}_all.deb\` | Debian e Ubuntu: \`sudo apt install ./pixellab_${V}_all.deb ./pixellab-ia_${V}_all.deb\` |
| \`pixellab-$V.tar.gz\` | código-fonte |
| \`LEIA-ME.txt\` | instruções nas 9 línguas do pouOS |
| \`SHA256SUMS\` | conferir: \`sha256sum -c SHA256SUMS\` (Mac: \`shasum -a 256 -c SHA256SUMS\`) |

Montado e testado pelo GitHub Actions a partir do código-fonte deste commit: pacotes do pouOS
instalados e testados em VMs FreeBSD 15.1 e 14.5; testes no Ubuntu com as mesmas versões de
bibliotecas do pouOS (Python 3.12, numpy 2.4, Pillow 13, OpenCV 4.13). Modelos de IA baixados das
fontes oficiais e conferidos por SHA-256.
EOF

(cd "$DIST" && rm -f SHA256SUMS && sha256sum $(ls | grep -v -e '^SHA256SUMS$' -e '^NOTAS.md$') > SHA256SUMS
 if [ -f .inteiros ]; then cat .inteiros >> SHA256SUMS; rm .inteiros; fi)
ls -la "$DIST"
