## introduction

[vpac](https://vpac.vorelabs.dev/) is a *versatile* package manager using the native V engine in [alpm.v](https://git.vorelabs.dev/diviocity/alpm.v), following pacman/libalpm behavior.

## features

vpac not only posses full pacman parity, but also extends on top of it:

- advanced orphan detection: `vpac d -tt` also lists the dependencies only an optdepends line keeps
- mirror ranking by latency and download speed (`vpac k`), written to the files the config requires
- pkgbuild repos, the AUR among them: search them, review a PKGBUILD, and build and install from them (`vpac b`, `vpac i -b`)
- verification against the package's mtree, not just its file list (`vpac v -kk`), and of the local db and the sync dependencies (`vpac v -D`, `vpac v -DD`)
- file lookup in the sync file dbs (`vpac f`), with regular expressions too
- a json event protocol for other frontends (`--ui ipc`)
- config file, written in [blip](https://git.vorelabs.dev/vorelabs/blip), that allows for powerful configuration

## quick start

Clone this repository, then:

```sh
./install.vsh          # asks a few questions, writes /etc/vpac.d/config.lip
v . -o vpac            # builds vpac into ./vpac
ln -sf $PWD/vpac /usr/local/bin/vpac
vpac k -w              # ranks the mirrors for your system into the config's mirror file
vpac s -r linux-lts    # search the sync databases
```

`install.vsh` also asks whether to keep vpac's database, cache, keys and hooks
in pacman's directories, whether to add the distro's repo of 32-bit libraries
(`multilib` on arch, `lib32` on artix), and whether to turn alpm.v's download
sandbox off.
Answer no to the first only if you mean to keep vpac's state apart from
pacman's: a separate database does not know the packages pacman installed.

Building needs the V compiler, `v`. It also needs the `alpm` and `blip`
modules, which V finds under its module directory. The native `alpm` backend
uses libarchive, libcurl, GPGME/GnuPG, libseccomp on Linux and libc. Production
builds no longer require libalpm headers or library. The alpm.v differential
suite deliberately keeps libalpm as an independent test reference.

The native backend switch is implemented; its complete public behavior and
logging audit remains tracked in [alpm.v issue #1](https://git.vorelabs.dev/diviocity/alpm.v/issues/1).
Changing a package's install reason preserves historical `md5`, `sha256` and
`pgp` validation markers in the local database. The engine's explicit legacy MD5
queries remain available; normal transactions use its current SHA256/signature
policy.

Cache selection skips entries that cannot serve as writable directories and
tries the next configured cache. An existing file at a cache path is preserved;
it is not treated as a directory just because mkdir reports that it exists.
Cache warnings are delivered through the terminal and IPC message channel.

Local metadata warnings and errors use the same message channel. Package info
keeps fields parsed before a metadata load fails; transactions still reject
failed loads.

Installed-package cache reads report invalid or duplicate entries and reject
directory read failures rather than accepting a partial package list. Symlinked
local package entries remain excluded.

Local database initialization honors the process umask and checks version-file
writes. A regular file at the local database path is reported as an open error
and is preserved. Initialization errors include their cause.

Repository failures retain their error type. Recoverable archive reads can be
retried, and a failed group lookup does not hide groups after the database is
repaired.

Repository metadata warnings and errors reach frontends in source order. A bad
entry reports its own parse failure, and a failed load exposes no partial cache.
Newline-terminated final values and lists remain readable.

Package-file info reports metadata warnings and retains the distinction between
invalid package metadata and an archive read failure. A malformed mtree falls
back to scanning the package's file list without rejecting a readable archive.

Raw signature failures deliver their GPGME error before the frontend's target
error. Embedded signature checks use the recorded package filename and work
without a package cache.

Database signature checks report missing signatures and trust rejection before
their target error. Key import questions use the existing frontend protocol;
declining them leaves the keyring unchanged. Package metadata follows the source
archive block boundaries, including embedded NUL handling.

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

- [X] good enough to keep along pacman
- [ ] can fully replace pacman
- [ ] can be installed on any compatible OS
- [ ] fully independent from upstream libalpm
