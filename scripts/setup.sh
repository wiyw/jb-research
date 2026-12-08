#!/bin/sh
set -eu

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export PATH="$HOME/.cargo/bin:$PATH"

echo "==> checking host platform"
if [ "$(uname -s)" != "Darwin" ]; then
  echo "setup.sh requires macOS. Stop here."
  exit 1
fi
if ! sysctl -n hw.optional.arm64 2>/dev/null | grep -q 1; then
  echo "setup.sh requires Apple Silicon (hw.optional.arm64 == 1). Stop here."
  exit 1
fi
if ! xcode-select -p >/dev/null 2>&1; then
  echo "installing Xcode command line tools"
  xcode-select --install >/dev/null 2>&1 || true
fi
for i in 1 2 3 4 5; do
  xcode-select -p >/dev/null 2>&1 && break
  sleep 30
done
xcode-select -p >/dev/null 2>&1

if ! command -v brew >/dev/null 2>&1; then
  echo "==> installing homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /home/linuxbrew/.linuxbrew/bin/brew shellenv)"

echo "==> installing tools"
brew install ipsw python@3 jq git

rust_version_ok() {
  command -v rustc >/dev/null 2>&1 || return 1
  rustc --version | awk '{ split($2, v, "."); exit !(v[1] > 1 || (v[1] == 1 && v[2] >= 98)) }'
}

if ! command -v zword >/dev/null 2>&1 || ! command -v zword-mcp >/dev/null 2>&1; then
  echo "==> preparing Rust for Zword (requires 1.98+)"
  if ! rust_version_ok; then
    if command -v rustup >/dev/null 2>&1; then
      rustup update stable
    else
      brew install rust
    fi
    export PATH="$HOME/.cargo/bin:$PATH"
  fi
  if ! rust_version_ok; then
    echo "error: Rust 1.98+ is required to build Zword." >&2
    echo "Install rustup from https://rustup.rs or run: brew install rust" >&2
    exit 1
  fi
  echo "==> installing Zword"
  cargo install --locked --force \
    --git https://github.com/sai2fast/zword \
    --bin zword --bin zword-mcp
fi

echo "==> verifying tools"
ipsw version
python3 --version
jq --version
zword --version
zword-mcp --version
if command -v cutter >/dev/null 2>&1; then
  cutter --version
else
  echo "Cutter is optional (visual GUI only): brew install --cask cutter"
fi

echo "==> registering Zword MCP"
zword-mcp setup --store "$REPO_ROOT/.zword" --import-root "$REPO_ROOT" || \
  echo "warning: zword-mcp setup did not finish; run it manually after fixing the client configuration"

echo "==> vphone-cli steps (manual)"
echo "1. download https://github.com/Lakr233/vphone-cli/releases/latest"
echo "2. unzip, move vphone-launchpad.app to /Applications"
echo "3. open once, complete Host Setup, install helper"
echo "4. ln -sf /Applications/vphone-launchpad.app/Contents/MacOS/vphone-launchpad-cli ~/.local/bin/"
echo "5. vphone-launchpad-cli status"
echo "6. vphone-launchpad-cli bundle install-release <version>"

echo "==> done"
