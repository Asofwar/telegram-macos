#!/bin/bash
set -eo pipefail
here=$(cd "$(dirname "$0")" && pwd); commit=$1; root=$here/tree
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
if [ ! -e "$root/.prepared" ]; then
  [ -d "$root" ] || git clone -q --filter=blob:none --no-checkout https://github.com/TelegramMessenger/telegram-macos -b loom "$root"
  cd "$root"
  git remote get-url fork >/dev/null 2>&1 || git remote add fork https://github.com/Asofwar/telegram-macos
  git fetch -q --filter=blob:none fork "$commit"
  git sparse-checkout set packages tools submodules third-party
  git checkout -q --detach "$commit"
  loom=$(git ls-tree HEAD packages/Loom | awk '{print $3}')
  (git init -q packages/Loom && git -C packages/Loom fetch -q --depth 1 https://github.com/TelegramMessenger/Loom "$loom" && git -C packages/Loom checkout -q FETCH_HEAD) &
  (git clone -q --depth 1 --filter=blob:none --no-checkout --single-branch --branch loom-macos-pin https://github.com/TelegramMessenger/Telegram-iOS.git submodules/telegram-ios && cd submodules/telegram-ios && git sparse-checkout set submodules/{Crc32,CryptoUtils,Utils,Emoji,EncryptionProvider,TelegramCore,Reachability,libphonenumber,ManagedFile,MediaPreuploadRegistry,MTProtoRustEngine/Primitives,MurMurHash32,NetworkLogging,OpenSSLEncryptionProvider,PasscodeCore,Postbox,sqlcipher,SSignalKit,StringTransliteration,TelegramApi,WebProxyTransport,MediaPlayer,FFMpegBinding,YuvConversion,RingBuffer,SimBindRules} third-party/lean-runtime build-system/SwiftTL && git checkout -q) &
  wait
  tar xzf "$here/generated-sources.tar.gz" -C submodules/telegram-ios
  S=submodules/telegram-ios/submodules
  cat > $S/RingBuffer/Package.swift <<'P'
// swift-tools-version:5.5
import PackageDescription
let package = Package(name: "RingBuffer", platforms: [.macOS(.v10_13)], products: [.library(name: "RingBuffer", targets: ["RingBuffer"])], targets: [
    .target(name: "RingBuffer", path: ".", exclude: ["BUILD"], sources: ["Sources"], publicHeadersPath: "PublicHeaders"),
])
P
  perl -pi -e 's#\.\./\.\./submodules/telegram-ios/submodules/SSignalKit#../SSignalKit#' $S/ManagedFile/Package.swift
  bash $S/TelegramApi/generate-swiftpm.sh > "$here/api.log" 2>&1
  find packages submodules -type f \( -name '*.c' -o -name '*.m' -o -name '*.mm' -o -name '*.cpp' -o -name '*.cc' -o -name '*.S' \) -not -path '*/.build/*' -not -path 'packages/Loom/*' -exec sh -c 'for f; do : > "$f"; done' _ {} +
  touch .prepared
fi
cd "$root/packages/QrStudioUI"
caffeinate -i swift build --build-system native --target QrStudioUITests -Xswiftc -gnone \
  -Xswiftc -Xfrontend -Xswiftc -experimental-skip-non-inlinable-function-bodies > "$here/deps.log" 2>&1 || { grep -E "error:|fatal" "$here/deps.log" | sort -u | head -40; exit 1; }
echo "interfaces built"
cat > Tests/QrStudioUITests/CallerCheck.swift <<'P'
import CoreGraphics
import FeatureNavigation
import LoomAppKit
import SharedCore
import SwiftSignalKit
import TelegramContext
@testable import QrStudioUI
func checkQrStudioCallers(image: CGImage) {
    AppActions.register(.qrStudioShareImage) { _, input in
        guard let window = input.2 as? Window else { return }
        _ = (input.0, input.1, window)
    }
    AppActions.register(.qrStudioCachedPatternGlyph) { _, _ in image }
    AppActions.register(.qrStudioLoadPatternGlyph) { _, _ in .single(image) }
}
P
status=0; python3 - <<'P' || status=$?
import json, os, re, subprocess, sys
text = open(".build/debug.yaml").read()
found = {}
for line in re.findall(r"^\s*args: (\[.*\])$", text, re.M):
    args = json.loads(line)
    if "-module-name" in args and args[0].endswith("swiftc"):
        found.setdefault(args[args.index("-module-name") + 1], args)
failed = False
for name in ["QrStudioModel", "QrStudioUI", "QrStudioModelTests", "QrStudioUITests"]:
    if name not in found:
        print(name, "NOT FOUND in the build plan"); failed = True; continue
    args = found[name]; clean = []; i = 0
    while i < len(args):
        if args[i] == "-Xfrontend" and "skip-non-inlinable" in args[i + 1]: i += 2; continue
        clean.append(args[i]); i += 1
    if name == "QrStudioUITests": clean.append(os.path.abspath("Tests/QrStudioUITests/CallerCheck.swift"))
    run = subprocess.run(clean, capture_output=True, text=True)
    out = run.stdout + run.stderr
    lines = sorted({l for l in out.splitlines() if "error:" in l or ("warning:" in l and "QrStudio" in l)})
    print(f"FULL COMPILE {name}: exit {run.returncode}, {sum('error:' in l for l in lines)} errors")
    print("\n".join(lines[:60])); failed |= run.returncode != 0
sys.exit(failed)
P
mkdir -p "$here/model" && cp -R Package.swift "$here/model/" && mkdir -p "$here/model/Sources" "$here/model/Tests"
cp -R Sources/QrStudioModel "$here/model/Sources/"; cp -R Tests/QrStudioModelTests "$here/model/Tests/"
perl -pi -e 's/#if os\(macOS\)/#if false/' "$here/model/Package.swift"
cd "$here/model" && caffeinate -i swift test 2>&1 | tail -5
exit $status
