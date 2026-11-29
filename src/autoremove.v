module main

import nspkg

// mirrors pacman's -Rns $(pacman -Qtdq) idiom: remove every orphaned
// package, letting the transaction pull in the dependencies that become
// unneeded along the way (recurse), dropping their config files (nosave)
fn autoremove(config ConfigAutoRemove) ! {
	mut ui := new_trans_ui(noconfirm: config.noconfirm)
	check_ask_db_lock(mut ui)

	mut handle := init_handle(ui)!
	defer { handle.release() or { went_on('release the nspkg handle', err) } }
	defer { ui.stop() }
	defer { trans_cleanup(handle) }

	mut s := ui.spinner(text: 'finding orphans')
	s.start()
	defer { stop_spinner(mut s) }

	mut pkgcache := local_pkgcache(handle)!

	orphs := orphan_pkgs(mut pkgcache, false)
	if orphs.len == 0 {
		stop_spinner(mut s)
		ui.pause()
		report('no orphans')
		return
	}
	// the config can hold a package even when it is an orphan
	check_hold(orphs.map(it.get_name()))!

	s.set_text('preparing removal')
	trans_begin(handle, nspkg.TransFlag.recurse | nspkg.TransFlag.no_save)!
	for pkg in orphs {
		handle.remove_pkg(pkg)!
	}

	trans_prepare_checked(handle)!

	// never empty: every orphan is a target, recurse only adds to them, and
	// without the unneeded flag libalpm drops no target, it fails instead
	victims := handle.trans_get_remove().pkgs()

	stop_spinner(mut s)

	// the transaction is the truth of what goes: a package held by the
	// config that only the recurse would reach counts for the hold list too
	check_hold(victims.map(it.get_name()))!

	if !trans_confirm(mut ui, handle, victims, .autoremove) {
		return
	}

	// the names are read before the commit, which frees the removed packages
	names := victims.map(it.get_name())

	mut s2 := ui.spinner(text: 'removing orphans')
	s2.start()
	defer { stop_spinner(mut s2) }
	trans_commit(handle)!
	stop_spinner(mut s2)
	// a frontend learns what went as from every transaction: a done event
	if ipc_on() {
		emit(DoneEvent{
			action:   'removed'
			packages: names
		})
		return
	}
	ui.say('removed ${success(names.len.str())} orphaned packages')
}
