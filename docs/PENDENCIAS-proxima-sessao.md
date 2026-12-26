# PixelLab — estado e pendências (25/12/2026)

## Estado
- Versão em vigor: **2.0.0**, a mesma que está no pouOS 1.0 (ISO de 16/12; código em `PouOS/apps/pixellab-2.0.0`).
  A única diferença entre o pouOS e a entrega de 08/12 era o lançador `bin/pixellab` (escolha direta do Python do
  sistema); ela já está aqui.
- Os arquivos da entrega 1.0.0 continuam na raiz do repositório (não foram removidos nem movidos, para não quebrar
  links): `INSTALAR.txt`, `SHA256SUMS`, `instalar-freebsd.sh`, `pixellab-1.0.0-fonte.tar.gz`, `pixellab_1.0.0_all.deb`.
- Testado em 25/12 com as versões de bibliotecas do pouOS 1.0 (Python 3.12, numpy 2.4.6, Pillow 13.0.0,
  OpenCV 4.14, PyQt5 5.15): núcleo, formatos (31 de 31) e interface passam.
- Modelos de IA: `scripts/preparar-modelos.py` baixa os 5 modelos das fontes oficiais e chega aos mesmos arquivos da
  entrega, byte a byte (as mesmas somas SHA-256, inclusive os dois convertidos). Isso também resolve, para o pouOS, a
  falta dos `.onnx` do PixelLab no repositório `PouOS` (item 3 do LEIA-PRIMEIRO de lá).

## Correção encontrada pelo Actions (25/12)
- **Lançador `pixellab`:** usava `python -m pixellab`, que põe a pasta atual na frente das outras. Rodado de dentro de
  uma pasta com uma subpasta `pixellab` (o código-fonte baixado, por exemplo), abria aquela cópia e não a instalada.
  Corrigido em `bin/pixellab`. **O lançador do pouOS 1.0 (ISO de 16/12) tem o mesmo problema**: vale levar o
  lançador novo para `PouOS/sistema/*/usr/local/bin/pixellab` na próxima rodada do pouOS.

## Correções da revisão automática do PR #2 (26/12, commit 9b62ea8)
- Serviço local aceita `Authorization: Bearer` (o documentado); `install.sh --ia` abre o .deb com dpkg-deb/ar;
  `--onnx`/`--heif` instalam no lugar certo; `baixar-modelos` confere e converte o detector de textos como o pacote;
  PSB com camadas (abrir, abrir como foto, gravar); miniaturas de RAW/HEIC/PSB/SVG/PDF na galeria; exemplo do
  `comando` no README. Testes novos para o serviço e o PSB.

## Decisões de 25/12
- Trabalhar no GitHub, no mesmo formato do projeto do pouOS (ver `docs/LEIA-PRIMEIRO.md`).
- Saída no formato do pouOS: pacotes pkg `pouos64` e `pouos32`, com modelos de IA, montados e testados em VMs
  FreeBSD 15.1 e 14.5 no Actions. As VMs do Actions são amd64; o pacote de 32 bits é independente de processador
  (Python puro, abi `FreeBSD:14:*`) e é testado na 14.5 amd64. Falta um teste num pouOS 32 bits de verdade.
- `.deb` do Debian/Ubuntu e código-fonte continuam sendo gerados.

## Pendências do PixelLab vindas do plano do pouOS (PouOS/docs/PENDENCIAS-proxima-sessao.md)
Mesmos códigos de lá; cada item vale para 64 e 32 bits.

- **I. Traduções — 9 línguas** (fr, pt-BR, pt, es, it, de, pl, ja, en). Hoje a interface do PixelLab está só em
  português. Fazer: textos da interface por Qt Linguist (`.ts`/`.qm`) seguindo o idioma do sistema e trocando ao
  vivo; assistente (regras em pt e en hoje: acrescentar as outras 7); página de manual, LEIA-ME, metainfo e `.desktop`
  (Name/Comment/Keywords traduzidos).
- **S. Menu global na barra superior.** O PixelLab usa `QMainWindow.menuBar()`. Conferir no Plasma (appmenu) e no
  XFCE (vala-panel-appmenu) que o menu sai da janela e aparece na barra, com o nome do app em negrito; se o app não
  exportar, o menu fica na janela (nunca some).
- **T. Fechar a janela não encerra o app.** `setQuitOnLastWindowClosed(False)`; « Encerrar PixelLab » no menu
  (Ctrl+Q) e no Dock; clicar no ícone com o app aberto e sem janela abre uma janela nova (ativação por DBus).
- **K. Contas do usuário.** Usar a pasta e as preferências do usuário logado (já usa XDG); conferir com usuário novo,
  home compartilhada e backup.
- **M. Isolamento « engarrafado ».** IA pesada (LaMa, Real-ESRGAN, IS-Net) com prioridade baixa e limite de threads e
  de memória (o perfil de hardware já limita a 40 MP no 32 bits); respeitar os limites rctl do pouOS; teste longo
  (horas) no instalado.
- **L. Abertura rápida.** Medir o tempo até a janela no pouOS; importar a IA só quando usada; integrar com o
  pré-carregamento do Governador.
- **R. Loja unificada.** Item do PixelLab com selo « nativo », ícone, prévia, descrição e versão; atualização a partir
  dos pacotes `pouos64`/`pouos32` da Release, sem sobrescrever as preferências.

## Outras pendências
- Testar o pacote `pouos32` num pouOS 32 bits real (ou numa VM i386) e o `pouos64` na ISO do pouOS.
- OpenCV 5 (já no PyPI): conferir a compatibilidade antes que chegue ao FreeBSD.
- i386: sem onnxruntime; a remoção de objetos usa o método clássico (o LaMa precisa do onnxruntime).
- Gabarito do recorte com cabelo e pelo (o benchmark de 08/12 não tinha esse tipo de foto).
