// Starts the game inside dune-city.app: the Godot program next to this one, with the game's folder.
#include <mach-o/dyld.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
int main(int n, char **v) {
	char raw[4096], me[4096], exe[4200], game[4200]; uint32_t size = sizeof raw;
	if (_NSGetExecutablePath(raw, &size) || !realpath(raw, me)) return 1;
	*strrchr(me, '/') = 0; snprintf(exe, sizeof exe, "%s/Godot", me); snprintf(game, sizeof game, "%s/../Resources/game", me);
	char **a = calloc(n + 4, sizeof *a); int k = 0; a[k++] = exe; a[k++] = "--path"; a[k++] = game;
	for (int i = 1; i < n; i++) if (strncmp(v[i], "-psn", 4)) a[k++] = v[i];
	execv(exe, a); perror("dune-city"); return 1;
}
