module vmakepkg

import os
import time

fn pkginfo_field(mut lines []string, key string, values []string) ! {
	for value in values {
		if value.bytes().any(it in [u8(0), 10, 13]) {
			return error('invalid newline or NUL in package field ${key}')
		}
		lines << '${key} = ${value}'
	}
}

fn payload_size(dir string) !u64 {
	mut size := u64(0)
	for name in os.ls(dir)! {
		path := os.join_path(dir, name)
		st := os.lstat(path)!
		if st.mode & 0o170000 == 0o040000 {
			size += payload_size(path)!
		} else {
			size += st.size
		}
	}
	return size
}

fn native_archive(desc NativeRecipe, name string, version string, pkg_arch string, pkg string, path string, hook string, recipe string) ! {
	spec := desc.spec
	mut payload := os.ls(pkg)!
	payload.sort()
	if payload.any(it.starts_with('.')) {
		return error('hidden top-level package members are reserved for package metadata')
	}
	mut lines := []string{}
	date := if os.getenv('SOURCE_DATE_EPOCH') != '' {
		os.getenv('SOURCE_DATE_EPOCH')
	} else {
		time.now().unix().str()
	}
	packager := os.getenv_opt('PACKAGER') or { 'vpac' }
	for key, values in {
		'pkgname':     [name]
		'pkgbase':     [spec.pkgnames[0]]
		'pkgver':      [version]
		'pkgdesc':     [spec.pkgdesc]
		'arch':        [pkg_arch]
		'builddate':   [date]
		'packager':    [packager]
		'size':        [payload_size(pkg)!.str()]
		'license':     desc.licenses
		'url':         [spec.url].filter(it != '')
		'depend':      spec.depends
		'makedepend':  spec.makedepends
		'checkdepend': spec.checkdepends
		'optdepend':   spec.optdepends
		'conflict':    spec.conflicts
		'provides':    spec.provides
		'backup':      spec.backup
	} {
		pkginfo_field(mut lines, key, values)!
	}
	os.write_file(os.join_path(pkg, '.PKGINFO'), lines.join('\n') + '\n')!
	digest, _ := file_digests(recipe)!
	mut build := []string{}
	for key, value in {
		'format':             '2'
		'pkgname':            name
		'pkgbase':            spec.pkgnames[0]
		'pkgver':             version
		'pkgarch':            pkg_arch
		'pkgbuild_sha256sum': digest
		'packager':           packager
		'builddate':          date
		'builddir':           os.dir(pkg)
		'startdir':           os.dir(recipe)
		'buildtool':          'vpac'
		'buildtoolver':       '1'
	} {
		pkginfo_field(mut build, key, [value])!
	}
	os.write_file(os.join_path(pkg, '.BUILDINFO'), build.join('\n') + '\n')!
	mut members := ['.PKGINFO', '.BUILDINFO']
	if hook != '' {
		os.cp(hook, os.join_path(pkg, '.NSPKG-HOOK'))!
		os.chmod(os.join_path(pkg, '.NSPKG-HOOK'), 0o755)!
		members << '.NSPKG-HOOK'
	}
	members << payload
	// a NUL list preserves every payload filename and bounds the argument list.
	list := path + '.files'
	os.write_file(list, members.join('\x00') + '\x00')!
	defer { os.rm(list) or { eprintln('remove archive file list: ${err}') } }
	common := ['--uid', '0', '--gid', '0', '--uname', 'root', '--gname', 'root', '-C', pkg, '--null',
		'-T', list]
	mut mtree := ['bsdtar', '-czf', os.join_path(pkg, '.MTREE'), '--format=mtree',
		'--options=!all,use-set,type,uid,gid,mode,time,size,sha256,link']
	mtree << common
	run(mtree)!
	members.insert(1, '.MTREE')
	os.write_file(list, members.join('\x00') + '\x00')!
	mut tar := ['bsdtar', '-cf', path, '--zstd', '--format=pax']
	tar << common
	run(tar)!
}
