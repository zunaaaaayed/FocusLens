#!/bin/zsh
# The WidgetKit extension is now built and signed with the containing Xcode app.
set -euo pipefail
exec "$(dirname "$0")/build_app.sh"
