#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")"
swift --version
git -c url."https://github.com/".insteadOf=git@github.com: submodule update --init --depth 1 -- packages/Loom third-party/twidget third-party/widget-sandbox
swift build --build-system native --package-path packages/WidgetRenderXPC --target WidgetRenderXPC 2>&1 | tee build.log | tail -40
echo "RESULT: WidgetRenderXPC compiled"
