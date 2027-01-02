# Próxima sessão — por onde começar

1. Ler `docs/PENDENCIAS-proxima-sessao.md`: o estado do PixelLab, as decisões de 25/12 e o que falta, por item.
2. Ler a última issue com o rótulo `actions`: é o resultado da última execução do GitHub Actions (cada etapa, o
   fim dos registros que falharam e o link da Release). Assim não é preciso refazer testes para saber onde parou.
3. Formato de trabalho (o mesmo do projeto do pouOS, decidido em 25/12):
   - o trabalho fica neste repositório (`dbtechnologia/pixellab`): `main` guarda as entregas; o trabalho da sessão
     vai num branch com pull request;
   - tudo é montado e testado no GitHub Actions a partir do código-fonte (`.github/workflows/construir.yml`):
     nada de subir binários feitos à mão; os modelos de IA vêm das fontes oficiais, conferidos por SHA-256;
   - cada execução abre uma issue com o resultado (erro ou conclusão) e fecha a anterior, para gastar pouca cota da IA;
   - a Release é publicada quando se cria a Release `v<versão>` no site do GitHub (ou se envia a tag): o workflow
     monta, testa e anexa os arquivos sozinho. A sessão do Claude não cria tags nem Releases (o envio de tags é
     recusado pelo proxy e a criação pela API exige a aprovação do Guilherme): ele cria a Release no site;
   - enquanto não há Release, os pacotes de cada execução ficam em « Artifacts » na página da execução (30 dias).
4. Diferença em relação ao pouOS: os arquivos gerados são os do formato do pouOS, e não uma imagem de disco:
   - `pixellab-<versão>-pouos64.pkg`: pouOS 1.0 64 bits (FreeBSD 15.1, amd64), abi `FreeBSD:15:*`;
   - `pixellab-<versão>-pouos32.pkg`: pouOS 1.0 32 bits (FreeBSD 14.5, i386), abi `FreeBSD:14:*`;
   - pacote `pixellab` do pkg, com os modelos de IA dentro (como está registrado no banco do pkg do pouOS) e as
     dependências py312 nas versões do pouOS (`packaging/pouos/dependencias-*.txt`);
   - `instalar-pouos.sh` escolhe a edição pela arquitetura; LEIA-ME nas 9 línguas;
   - continuam também o `.deb` do Debian/Ubuntu e o código-fonte (regra de não remover nada).
   - Arquivos de até 2 GiB vão inteiros para a Release; acima disso, `scripts/montar-entrega.sh` divide em
     pedaços `.001…` com juntadores para Mac (Mojave incluído), Linux e Windows.
5. Regras: não remover nada; padrão pouOS (mac style); 64 e 32 bits; 9 línguas; relatório curto e honesto.
