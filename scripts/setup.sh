#!/bin/sh
set -eu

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
brew install ipsw cutter rizin python@3 jq git

echo "==> verifying tools"
ipsw version
cutter --version
python3 --version
jq --version
rizin --version 2>/dev/null || true

echo "==> vphone-cli steps (manual)"
echo "1. download https://github.com/Lakr233/vphone-cli/releases/latest"
echo "2. unzip, move vphone-launchpad.app to /Applications"
echo "3. open once, complete Host Setup, install helper"
echo "4. ln -sf /Applications/vphone-launchpad.app/Contents/MacOS/vphone-launchpad-cli ~/.local/bin/"
echo "5. vphone-launchpad-cli status"
echo "6. vphone-launchpad-cli bundle install-release <version>"

echo "==> done"
