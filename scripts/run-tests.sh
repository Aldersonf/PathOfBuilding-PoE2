#!/bin/sh
# Single entry point for tests, used locally, by release.sh and by the upstream-watch workflow.
# Same command as PoB's own CI (.github/workflows/test.yml): `busted --lua=<luajit> <spec>` from the repo root,
# where .busted switches to src/ and loads HeadlessWrapper.lua. Spec paths are therefore relative to src/.
#
#   scripts/run-tests.sh                      wizard specs (default; skips specs tagged slow)
#   scripts/run-tests.sh --tags=slow ../spec/Wizard   only the slow ones (determinism): run before every release
#   scripts/run-tests.sh ../spec              everything, including PoB's own System specs
#   scripts/run-tests.sh ../spec/Wizard/spike_spec.lua
#
# PoB's System specs are upstream's to keep green, so they are not in the default run
# (upstream CI was itself red on 8909711e5, TestPowerReport). Run them whenever a core file changes.
set -eu
cd "$(dirname "$0")/.."

LUA="${POB_LUA:-luajit}"
BUSTED=busted
case "$(uname -s)" in
MINGW*|MSYS*|CYGWIN*)
	# Windows: stock LuaJIT can't parse PoB's `+=`; use a frontend linked to PoB's runtime/lua51.dll (scripts/win/pobluajit.c).
	[ -n "${POB_LUA:-}" ] || LUA="$HOME/pob-luajit/pobluajit.exe"
	[ -x "$LUA" ] || { echo "PoB Lua frontend not found at $LUA - build it, see scripts/win/pobluajit.c"; exit 2; }
	# shortcut: assumes busted was installed with `luarocks install busted` into ~/.luarocks; add your rocks tree to LUA_PATH otherwise.
	# Prepended, not defaulted: a LuaJIT installer may already set LUA_PATH without these.
	ROCKS="$(cygpath -w "$HOME/.luarocks")"
	RUNTIME="$(cygpath -w "$PWD/runtime")"
	export PATH="$PWD/runtime:$HOME/.luarocks/bin:$PATH"
	export LUA_PATH="$ROCKS\\share\\lua\\5.1\\?.lua;$ROCKS\\share\\lua\\5.1\\?\\init.lua;${LUA_PATH:-;}"
	export LUA_CPATH="$RUNTIME\\?.dll;$ROCKS\\lib\\lua\\5.1\\?.dll;${LUA_CPATH:-;}"
	BUSTED=busted.bat
	;;
esac

command -v "$BUSTED" >/dev/null || { echo "busted not installed: luarocks install busted"; exit 2; }
[ $# -gt 0 ] || set -- --exclude-tags=slow ../spec/Wizard
exec "$BUSTED" --lua="$LUA" "$@"
