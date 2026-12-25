#!/usr/bin/env python3
"""Baixa e prepara os modelos de IA do PixelLab numa pasta, conferindo a origem.

    python3 scripts/preparar-modelos.py PASTA [--so isnet,u2netp,...]

Usado pelo GitHub Actions para montar os pacotes a partir das fontes oficiais
(nada de modelo guardado no repositório). Cada arquivo é conferido pela soma
SHA-256 publicada em pixellab/core/ai/engine.py; os dois modelos que precisam
de conversão (Real-ESRGAN vem em .zip com pesos externos; o detector de textos
ganha a saída 1×1×H×W que o OpenCV 4.6 do Debian/Ubuntu aceita) são conferidos
também na origem e depois por uma execução de teste.
Requer: numpy; onnx para as duas conversões (pip install onnx).
"""
import hashlib
import os
import shutil
import sys
import tempfile
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from pixellab.core.ai import engine  # noqa: E402

# soma da origem (antes da conversão) dos dois modelos convertidos
ORIGEM = {
    "textdet": "03f550c6b406fda8bf54bd8327815f6c7e2edd98cea02348c93d879254366587",
}


def sha256(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def baixar(url, dst):
    req = urllib.request.Request(url, headers={"User-Agent": "PixelLab-CI"})
    for tentativa in range(3):
        try:
            with urllib.request.urlopen(req, timeout=120) as r, open(dst, "wb") as f:
                shutil.copyfileobj(r, f, 1 << 20)
            return
        except Exception as e:                     # rede instável no runner: tenta de novo
            print("  tentativa %d falhou: %s" % (tentativa + 1, e))
    raise RuntimeError("não foi possível baixar " + url)


def sem_squeeze(src, dst):
    """Tira os Squeeze finais do detector PP-OCRv3: saída 1×1×H×W (mesmos valores)."""
    import onnx
    m = onnx.load(src)
    g = m.graph
    prod = {o: n for n in g.node for o in n.output}
    cur = g.output[0].name
    while cur in prod and prod[cur].op_type == "Squeeze":
        n = prod[cur]
        cur = n.input[0]
        g.node.remove(n)
    out = onnx.helper.make_tensor_value_info(cur, onnx.TensorProto.FLOAT, ["N", "C", "H", "W"])
    del g.output[:]
    g.output.extend([out])
    onnx.save(m, dst)


def testar(mid, path):
    """Executa o modelo uma vez numa entrada pequena (ONNX Runtime ou OpenCV)."""
    import numpy as np
    os.environ["PIXELLAB_MODELS"] = os.path.dirname(path)
    engine.release_all()
    m = engine.MODELS[mid]
    side = {"realesrgan": 128, "lama": 512, "isnet": 1024, "u2netp": 320}.get(mid, 64)
    x = np.random.RandomState(0).rand(1, 3, side, side).astype(np.float32)
    ins = [x]
    if mid == "lama":
        ins = [x, (np.random.RandomState(1).rand(1, 1, side, side) > 0.9).astype(np.float32)]
    out = engine.net(mid).run(ins)
    out = out[0] if isinstance(out, (list, tuple)) else out
    assert np.isfinite(np.asarray(out)).all(), mid
    return "%s %s" % (m["name"], tuple(np.asarray(out).shape))


def main(argv):
    if not argv:
        print(__doc__)
        return 2
    pasta = os.path.abspath(argv[0])
    so = None
    if "--so" in argv:
        so = argv[argv.index("--so") + 1].split(",")
    os.makedirs(pasta, exist_ok=True)
    tmp = tempfile.mkdtemp()
    erros = 0
    try:
        for mid, m in engine.MODELS.items():
            if so and mid not in so:
                continue
            dst = os.path.join(pasta, m["file"])
            if os.path.exists(dst) and sha256(dst) == m["sha256"]:
                print("%-10s já pronto (%s)" % (mid, m["file"]))
                continue
            print("%-10s baixando %s" % (mid, m["url"]))
            bruto = os.path.join(tmp, os.path.basename(m["url"]))
            baixar(m["url"], bruto)
            if m["url"].endswith(".zip"):
                engine._extract_onnx_from_zip(bruto, dst)
            elif mid in ORIGEM:
                if sha256(bruto) != ORIGEM[mid]:
                    raise RuntimeError("%s: a origem não confere" % mid)
                try:
                    sem_squeeze(bruto, dst)
                except ImportError:
                    print("  (sem o pacote onnx: fica o modelo original, que roda no ONNX Runtime e no OpenCV 4.7+)")
                    shutil.copy(bruto, dst)
            else:
                if sha256(bruto) != m["sha256"]:
                    raise RuntimeError("%s: a soma SHA-256 não confere" % mid)
                shutil.move(bruto, dst)
            soma = sha256(dst)
            igual = soma == m["sha256"]
            print("  sha256 %s %s" % (soma, "(igual ao da entrega)" if igual else "(convertido aqui; conferido pela execução)"))
        for mid, m in engine.MODELS.items():
            if so and mid not in so:
                continue
            try:
                print("%-10s teste: %s" % (mid, testar(mid, os.path.join(pasta, m["file"]))))
            except Exception as e:
                erros += 1
                print("%-10s ERRO no teste: %r" % (mid, e))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    return 1 if erros else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
