## introduction

vpac is a *versatile* package manager using [nspkg](https://github.com/vinixware/nspkg), following pacman/libalpm behavior.

## features

vpac not only posses full pacman parity, but also extends on top of it:

- advanced orphan detection: `vpac d -tt` also lists the dependencies only an optdepends line keeps
- mirror ranking by latency and download speed (`vpac k`), written to the files the config requires
- pkgbuild repos, the AUR among them: search them, review a PKGBUILD, and build and install from them (`vpac b`, `vpac i -b`)
- verification against the package's mtree, not just its file list (`vpac v -kk`), and of the local db and the sync dependencies (`vpac v -D`, `vpac v -DD`)
- file lookup in the sync file dbs (`vpac f`), with regular expressions too
- a json event protocol for other frontends (`--ui ipc`)
- configuration programs evaluated by Vile

## installation

#### Arch packages

GitHub Actions builds an x86_64 package on pushes to `main`, `v*` tags,
pull requests, and manual runs. Download `vpac-arch-x86_64` from the
[Arch Linux package workflow](https://github.com/vinixware/vpac/actions/workflows/arch-package.yml),
extract it, and install the package:

```sh
sudo pacman -U ./vpac-*.pkg.tar.zst
```

The package uses pacman's database, cache and keyring, with Arch's `core`
and `extra` repositories and the AUR enabled. On another Arch based distro,
run `vpac-setup` before using vpac to choose the distro and paths, or edit
`/etc/vpac.d/config.vile` and its mirror file. Pacman preserves these files
on upgrades. `vpac-setup` is compiled and needs no V installation.

The build pins the V development compiler and bootstrap revisions used by
[vinix-ports](https://github.com/vinix-ports/vinix-ports/blob/main/.github/workflows/busybox-sources.sh),
and downloads pinned nspkg, Vile and stutter sources from `vinixware` on
GitHub. V is needed separately to build V package recipes; ordinary package
operations and native Vile/Scheme recipes use the installed binary.

#### prerequisites

[V](https://vlang.io/) (latest git),
[nspkg](https://github.com/vinixware/nspkg),
[vile](https://github.com/vinixware/vile),
[stutter](https://github.com/vinixware/stutter)


```sh
# clone the repository
git clone https://github.com/vinixware/vpac
cd vpac

# asks a few questions, writes /etc/vpac.d/config.vile
./install.vsh

# builds vpac into ./vpac
v . -o vpac

# link vpac to /usr/local/bin/vpac
ln -sf $PWD/vpac /usr/local/bin/vpac

# ranks the mirrors for your system into the config's mirror file
vpac k -w

# search the sync databases
vpac s -r gcc

```

`install.vsh` also asks whether to keep vpac's database, cache, keys and hooks
in pacman's directories, whether to add the distro's repo of 32-bit libraries
(`multilib` on arch, `lib32` on artix), and whether to turn nspkg's download
sandbox off.

answer no to the pacman paths question if you mean to keep vpac's state apart from
pacman's: a separate database does not know the packages pacman installed.

## docs

in the process of being reworked

## coming soon

- configuration profiles
- state snapshots
- extended flake-like functionality
