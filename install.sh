#!/usr/bin/env bash
set -e

echo "▸ Parmana 2.0 installer"

# Pick a compatible Python (prefer 3.12 / 3.11 / 3.13 / 3.10 for widest wheel support)
PYTHON_BIN=""
for cand in python3.12 python3.11 python3.13 python3.10 python3; do
  if command -v "$cand" &>/dev/null; then
    VER=$("$cand" -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')")
    MAJOR=${VER%%.*}
    MINOR=${VER##*.}
    if [ "$MAJOR" -eq 3 ] && [ "$MINOR" -ge 10 ]; then
      PYTHON_BIN="$cand"
      break
    fi
  fi
done

if [ -z "$PYTHON_BIN" ]; then
  echo "✗ Python 3.10+ not found. Install Python 3.11 or 3.12 and retry."
  exit 1
fi

echo "▸ Using $PYTHON_BIN ($($PYTHON_BIN --version))"

# Clone or update (skip if already inside repo)
if [ -f "main.py" ] && [ -f "requirements.txt" ]; then
  echo "▸ Running inside Parmana-2.0 directory."
elif [ -d "Parmana-2.0" ]; then
  echo "▸ Directory exists — pulling latest..."
  cd Parmana-2.0 && git pull -q
else
  echo "▸ Cloning Parmana 2.0..."
  git clone -q https://github.com/EleshVaishnav/Parmana-2.0.git
  cd Parmana-2.0
fi

# Virtual environment
if [ ! -d ".venv" ]; then
  echo "▸ Creating virtual environment..."
  "$PYTHON_BIN" -m venv .venv
fi

source .venv/bin/activate
pip install --disable-pip-version-check --no-input --upgrade pip -q

# Install dependencies (--full for vector memory + all 25+ provider SDKs)
if [ "$1" = "--full" ]; then
  echo "▸ Installing full dependencies (including ChromaDB & extra SDKs)..."
  pip install --disable-pip-version-check --no-input -r requirements-full.txt -q
else
  echo "▸ Installing core dependencies (fast setup)..."
  pip install --disable-pip-version-check --no-input -r requirements.txt -q
fi

# .env setup
if [ ! -f ".env" ]; then
  if [ -f "env.example" ]; then
    cp env.example .env
  elif [ -f ".env.example" ]; then
    cp .env.example .env
  fi
  echo "▸ .env created — add your API keys (or run Ollama locally)."
else
  echo "▸ .env already exists — skipping."
fi

# Install global 'parmana' launcher if ~/.local/bin exists or can be created
if [ -f "parmana.sh" ]; then
  chmod +x parmana.sh
  mkdir -p "$HOME/.local/bin"
  ln -sf "$(pwd)/parmana.sh" "$HOME/.local/bin/parmana"
fi

echo ""
echo "✓ Ready! Start Parmana 2.0:"
echo "  ./parmana.sh   (or: parmana)"
echo ""
echo "Optional full stack (ChromaDB vector memory, Telegram, extra cloud SDKs):"
echo "  pip install -r requirements-full.txt"
