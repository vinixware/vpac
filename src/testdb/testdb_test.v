module testdb

import os

fn test_desc_says_only_what_there_is() {
	bare := Pkg{
		name: 'bare'
	}
	assert bare.desc() == '%NAME%\nbare\n\n%VERSION%\n1.0-1\n\n%ARCH%\nany\n\n%REASON%\n0\n\n'
	full := Pkg{
		name:       'full'
		version:    '2:3.0-4'
		reason:     1
		depends:    ['a>=1', 'b']
		optdepends: ['c: for more']
		provides:   ['virt=2']
		conflicts:  ['rival']
		groups:     ['g1', 'g2']
	}.desc()
	assert full.contains('%VERSION%\n2:3.0-4\n\n') && full.contains('%REASON%\n1\n\n')
	assert full.contains('%DEPENDS%\na>=1\nb\n\n')
	assert full.contains('%OPTDEPENDS%\nc: for more\n\n')
	assert full.contains('%PROVIDES%\nvirt=2\n\n') && full.contains('%CONFLICTS%\nrival\n\n')
	assert full.contains('%GROUPS%\ng1\ng2\n\n')
	// every section ends in its blank line, the last one too
	assert full.ends_with('\n\n')
}

fn test_write_local_edges() ! {
	db := os.join_path(os.vtmp_dir(), 'vpac_testdb_${os.getpid()}')
	defer { os.rmdir_all(db) or {} }
	// no packages: an empty db, which is a version file and nothing else
	write_local(db, [])!
	assert os.ls(os.join_path(db, 'local'))! == ['ALPM_DB_VERSION']
	assert os.read_file(os.join_path(db, 'local', 'ALPM_DB_VERSION'))! == '9\n'
	write_local(db, [Pkg{
		name:  'a'
		files: ['usr/', 'usr/bin/', 'usr/bin/a']
	}, Pkg{
		name:     'broken'
		version:  '2-1'
		no_files: true
	}])!
	assert os.read_file(os.join_path(db, 'local', 'a-1.0-1', 'files'))! == '%FILES%\nusr/\nusr/bin/\nusr/bin/a\n\n'
	assert os.exists(os.join_path(db, 'local', 'broken-2-1', 'desc'))
	assert !os.exists(os.join_path(db, 'local', 'broken-2-1', 'files'))
	// a second write adds to the db and leaves what was there
	write_local(db, [Pkg{
		name: 'later'
	}])!
	mut names := os.ls(os.join_path(db, 'local'))!
	names.sort()
	assert names == ['ALPM_DB_VERSION', 'a-1.0-1', 'broken-2-1', 'later-1.0-1']
	// a package with no files has a file list, empty
	assert os.read_file(os.join_path(db, 'local', 'later-1.0-1', 'files'))! == '%FILES%\n\n\n'
}
