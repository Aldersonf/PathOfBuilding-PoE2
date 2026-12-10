/* Minimal Lua frontend linked to PoB's patched runtime/lua51.dll (supports `+=`), so busted can run PoB specs on Windows.
   Usage: pobluajit script.lua [args...]   (all busted --lua needs)
   Build (MinGW gcc + any LuaJIT 2.1 headers), from the repo root:
     gcc -O2 -o ~/pob-luajit/pobluajit.exe scripts/win/pobluajit.c -I<luajit>/include -Lruntime -llua51
   scripts/run-tests.sh finds it at ~/pob-luajit/pobluajit.exe, or set POB_LUA. */
#include <stdio.h>
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"

static int traceback(lua_State *L) {
	luaL_traceback(L, L, lua_tostring(L, 1), 1);
	return 1;
}

int main(int argc, char **argv) {
	if (argc < 2) { fprintf(stderr, "usage: pobluajit script.lua [args]\n"); return 2; }
	lua_State *L = luaL_newstate();
	luaL_openlibs(L);
	lua_createtable(L, argc, 0);
	for (int i = 0; i < argc; i++) { lua_pushstring(L, argv[i]); lua_rawseti(L, -2, i - 1); }
	lua_setglobal(L, "arg");
	lua_pushcfunction(L, traceback);
	if (luaL_loadfile(L, argv[1])) { fprintf(stderr, "%s\n", lua_tostring(L, -1)); return 1; }
	for (int i = 2; i < argc; i++) lua_pushstring(L, argv[i]);
	if (lua_pcall(L, argc - 2, 0, 1)) { fprintf(stderr, "%s\n", lua_tostring(L, -1)); return 1; }
	lua_close(L);
	return 0;
}
