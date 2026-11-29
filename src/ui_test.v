module main

import nspkg
import json2
import os

fn test_restart_download_bar() {
	mut ui := new_trans_ui()
	defer { ui.stop() }
	mut bar := ui.download_bar('a.pkg', 100, '', true)
	bar.set(60)
	assert bar.value() == 60
	// libalpm starts the file over from the next mirror: so does the bar
	ui.restart_download_bar('a.pkg')
	assert bar.value() == 0
	// a file with no bar drawn yet has nothing to restart, and gets no bar
	ui.restart_download_bar('b.pkg')
	assert 'b.pkg' !in ui.dbars
}

fn test_download_retry_through_the_callback() {
	// the callback libalpm calls: a retry that starts over resets the bar,
	// one that resumes leaves it where it was
	mut ui := new_trans_ui()
	defer { ui.stop() }
	mut p := nspkg.DownloadEventProgress{
		downloaded: 40
		total:      100
	}
	cb_download(voidptr(ui), c'a.pkg', .progress, voidptr(&p))
	mut bar := ui.dbars['a.pkg'] or { panic('no bar for a.pkg') }
	assert bar.value() == 40
	mut resume := nspkg.DownloadEventRetry{
		resume: 1
	}
	cb_download(voidptr(ui), c'a.pkg', .retry, voidptr(&resume))
	assert bar.value() == 40
	mut over := nspkg.DownloadEventRetry{
		resume: 0
	}
	cb_download(voidptr(ui), c'a.pkg', .retry, voidptr(&over))
	assert bar.value() == 0
}

fn test_stop_twice_is_one_stop() {
	// rank stops the display before it prints and again in its defer: the
	// second stop finds nothing left to do
	mut ui := new_trans_ui()
	mut m := ui.meter(3, 'probing')
	m.start()
	m.add(3)
	ui.stop()
	ui.stop()
	// and a ui that never drew stops just as well
	mut quiet := new_trans_ui()
	quiet.stop()
	quiet.stop()
}

fn test_stop_spinner_twice_is_one_finish() {
	// a mode stops its spinner before a prompt or a print, and its defer
	// stops it again on every way out
	mut ui := new_trans_ui()
	defer { ui.stop() }
	mut s := ui.spinner(text: 'working')
	s.start()
	stop_spinner(mut s)
	assert s.is_done()
	stop_spinner(mut s)
	assert s.is_done()
}

fn test_phase_finishes_once_under_a_frontend() ! {
	// under --ui ipc a phase is events: the second finish sends no second
	// done, and a phase that never started sends nothing at all
	path := os.join_path(os.vtmp_dir(), 'vpac_test_phase_${os.getpid()}')
	mut f := os.create(path)!
	defer { os.rm(path) or {} }
	saved_kind, saved_fd := ui_kind, ipc_fd
	ui_kind, ipc_fd = 'ipc', f.fd
	mut ui := new_trans_ui()
	mut s := ui.spinner(text: 'working')
	s.start()
	stop_spinner(mut s)
	stop_spinner(mut s)
	mut never := ui.spinner(text: 'skipped')
	stop_spinner(mut never)
	ui.stop()
	ui_kind, ipc_fd = saved_kind, saved_fd
	f.close()
	states := os.read_lines(path)!.map(json2.decode[json2.Any](it)!.as_map()['state']!.str())
	assert states == ['start', 'done']
}

fn test_nspkg_log_line() ! {
	path := os.join_path(os.vtmp_dir(), 'vpac_test_alpmlog_${os.getpid()}')
	mut f := os.create(path)!
	defer { os.rm(path) or {} }
	saved_kind, saved_fd := ui_kind, ipc_fd
	ui_kind, ipc_fd = 'ipc', f.fd
	mut ui := new_trans_ui()
	// vpac's own walk looks up what the prepare looks up again: said once,
	// then, not during the walk
	ui.walking = true
	nspkg_log_line(voidptr(ui), 2, c'during the walk\n')
	ui.walking = false
	// libalpm's lines end in a newline, which the event does not carry
	nspkg_log_line(voidptr(ui), 2, c'a warning\n')
	nspkg_log_line(voidptr(ui), nspkg_log_error, c'an error\n')
	// nothing to say, or no ui to say it on: nothing
	nspkg_log_line(voidptr(ui), 2, c'  \n')
	nspkg_log_line(unsafe { nil }, 2, c'no ui')
	ui_kind, ipc_fd = saved_kind, saved_fd
	f.close()
	events := os.read_lines(path)!.map(json2.decode[json2.Any](it)!.as_map())
	assert events.map(it['text']!.str()) == ['a warning', 'an error']
	assert events.all(it['warning']!.bool())
	assert 'error' !in events[0]
	assert events[1]['error']!.bool()
}
