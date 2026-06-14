#!/usr/bin/env bash
# Cross-platform setup (Linux + macOS). Creates a venv, installs deps (CPU-only torch on
# Linux unless GPU=1), generates the dataset, and builds the stores.
set -e

PY=${PYTHON:-python3}

echo "==> Creating virtual environment (.venv)"
$PY -m venv .venv
# shellcheck disable=SC1091
source .venv/bin/activate

echo "==> Installing dependencies"
pip install --upgrade pip >/dev/null

# On Linux, install a CPU-only torch first so sentence-transformers doesn't pull the large
# NVIDIA CUDA stack (~2-3 GB). Set GPU=1 to use the default CUDA build instead.
# (macOS torch from PyPI is already CPU/MPS, so it needs no special handling.)
if [ "$(uname -s)" = "Linux" ] && [ "${GPU:-0}" != "1" ]; then
  echo "    installing CPU-only torch (run 'GPU=1 bash setup.sh' to use the CUDA build)"
  pip install torch --index-url https://download.pytorch.org/whl/cpu
fi

pip install -r requirements.txt

echo "==> Building dataset + stores"
python data/build_dataset.py
python -m ingest.build_vectors
python -m ingest.build_graph

if [ ! -f .env ]; then
  cp .env.example .env
  echo "==> Created .env — add your GROQ_API_KEY (or set LLM_PROVIDER=stub to run offline)"
fi

echo ""
echo "Setup complete. Next:"
echo "  1. Add your free Groq API key to .env   (GROQ_API_KEY=...  -- console.groq.com)"
echo "  2. source .venv/bin/activate"
echo "  3. python run_all.py        # benchmark"
echo "     streamlit run app.py     # dashboard"
echo ""
echo "  No key? Run fully offline:  LLM_PROVIDER=stub python run_all.py"
