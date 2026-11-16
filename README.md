## introduction

[vpac](https://vpac.vorelabs.dev/) is a *versatile* package manager using [alpm](https://git.vorelabs.dev/vorelabs/alpm), following pacman/libalpm behavior.

## features

vpac not only posses full pacman parity, but also extends on top of it:

- advanced orphan detection: `vpac d -tt` also lists the dependencies only an optdepends line keeps
- mirror ranking by latency and download speed (`vpac k`), written to the files the config requires
- pkgbuild repos, the AUR among them: search them, review a PKGBUILD, and build and install from them (`vpac b`, `vpac i -b`)
- verification against the package's mtree, not just its file list (`vpac v -kk`), and of the local db and the sync dependencies (`vpac v -D`, `vpac v -DD`)
- file lookup in the sync file dbs (`vpac f`), with regular expressions too
- a json event protocol for other frontends (`--ui ipc`)
- config file, written in [blip](https://git.vorelabs.dev/vorelabs/blip), that allows for powerful configuration

## installation

> WARNING: broken as of now due to blip introducting breaking changes. vpac is currently being migrated over to a more fit lisp dialect.

#### prerequisites

[V](https://vlang.io/) (latest git),
[alpm](https://git.vorelabs.dev/vorelabs/alpm),
[blip](https://git.vorelabs.dev/vorelabs/blip)


```sh
# clone the repository
git clone https://git.vorelabs.dev/vorelabs/vpac
cd vpac

# asks a few questions, writes /etc/vpac.d/config.lip
./install.vsh

# builds vpac into ./vpac
v . -o vpac

# link vpac to /usr/local/bin/vpac
ln -sf $PWD/vpac /usr/local/bin/vpac

# ranks the mirrors for your system into the config's mirror file
vpac k -w

# search the sync databases
vpac s -r linux-lts

```

`install.vsh` also asks whether to keep vpac's database, cache, keys and hooks
in pacman's directories, whether to add the distro's repo of 32-bit libraries
(`multilib` on arch, `lib32` on artix), and whether to turn alpm.v's download
sandbox off.

answer no to the first only if you mean to keep vpac's state apart from
pacman's: a separate database does not know the packages pacman installed.

`v test src` and `v test vmakepkg` run the test suites.

## docs

see the [wiki](https://git.vorelabs.dev/vorelabs/vpac/wiki)

## coming soon

- drop-in pacman shim
- configuration profils
- state snapshots
- extended flake-like makepkg

## state

an honest assessment of vpac's state:

- [X] fully independent from upstream libalpm
- [X] good enough to keep along pacman
- [ ] can fully replace pacman
- [ ] can be installed on any compatible OS
