module main

import vile.scheme

fn config_strings(values []string) scheme.Value {
	return scheme.list(values.map(scheme.string_value(it)))
}

// Bind the actual defaults so an assignment can refer to the current value.
fn bind_config_settings(mut vm scheme.VM) ! {
	vm.eval($embed_file('config_objects.scm').to_string())!
	vm.register('vpac-repositories!', replace_config_repositories)!
	vm.register('vpac-update-bindings!', update_config_bindings)!
	mut settings := {
		'repositories':            scheme.nil_value()
		'path-root':               scheme.string_value(root_path)
		'path-db':                 scheme.string_value(db_path)
		'path-log':                scheme.string_value(cfg_logfile)
		'path-gpg':                scheme.string_value(cfg_gpgdir)
		'path-syslog':             scheme.boolean(cfg_syslog)
		'path-cache':              config_strings(cfg_cachedirs)
		'path-hook':               config_strings(cfg_hookdirs)
		'path-build':              scheme.string_value(pkgbuild_dir)
		'pkg-arch':                scheme.string_value(arch)
		'pkg-hold':                config_strings(cfg_hold)
		'pkg-ignore':              config_strings(cfg_ignore)
		'pkg-ignoregroup':         config_strings(cfg_ignore_groups)
		'pkg-noupgrade':           config_strings(cfg_noupgrade)
		'pkg-noextract':           config_strings(cfg_noextract)
		'network-connections':     scheme.integer(parallel_downloads)
		'network-protocols':       config_strings(cfg_protocols)
		'network-user':            scheme.string_value(download_user)
		'network-siglevel':        config_strings(siglevel_names.keys().filter(cfg_siglevel.has(siglevel_names[it])))
		'network-disable-timeout': scheme.boolean(cfg_disable_timeout)
		'network-disable-sandbox': scheme.boolean(cfg_disable_sandbox)
		'rank-parallel':           scheme.integer(rank_parallel)
		'rank-timeout':            scheme.integer(rank_timeout)
		'rank-top':                scheme.integer(rank_top)
		'rank-dir':                scheme.string_value(rank_dir)
		'rank-candidates':         scheme.integer(rank_speed_candidates)
		'rank-retest':             scheme.integer(rank_retest)
		'rank-completion':         scheme.real(rank_min_completion)
		'rank-max-delay':          scheme.integer(rank_max_delay)
		'pkgbuild-makepkg':        scheme.string_value(pkgbuild_makepkg)
		'pkgbuild-depth':          scheme.integer(pkgbuild_depth)
		'pkgbuild-timeout':        scheme.integer(pkgbuild_rpc_timeout)
		'options-root':            scheme.string_value(root_provider)
		'options-color':           scheme.string_value(opt_color)
		'options-sync-age':        scheme.integer(sync_max_age / 3600)
		'options-suggest':         scheme.real(suggest_thold)
		'options-verbose':         scheme.boolean(cfg_verbose)
		'search-fields':           config_strings(cfg_search_fields)
		'search-thold':            scheme.real(cfg_search_thold)
		'clean-keep':              scheme.integer(cfg_clean_keep)
		'tree-depth':              scheme.integer(cfg_tree_depth)
		'progress-style':          scheme.string_value(cfg_progress.style)
		'progress-length':         scheme.integer(cfg_progress.length)
		'progress-percent':        scheme.boolean(cfg_progress.percent)
		'progress-eta':            scheme.boolean(cfg_progress.eta)
		'progress-elapsed':        scheme.boolean(cfg_progress.elapsed)
		'progress-rate':           scheme.boolean(cfg_progress.rate)
		'progress-delay':          scheme.integer(cfg_progress.delay)
		'spinner-frames':          config_strings(cfg_progress.frames)
		'spinner-interval':        scheme.integer(cfg_progress.interval)
		'spinner-done':            scheme.string_value(cfg_progress.done)
		'spinner-elapsed':         scheme.boolean(cfg_progress.timed)
	}
	for key, flag in option_flags { settings['options-${key}'] = scheme.boolean(opt_flags[flag]) }
	for role, styles in theme { settings['color-${role}'] = config_strings(styles) }
	for part in ['start', 'end', 'fill', 'head', 'empty'] {
		settings['progress-${part}'] = scheme.string_value(cfg_progress.parts[part])
	}
	mut rules := []string{cap: settings.len}
	mut groups := {
		'repo': true
	}
	for name, value in settings {
		vm.define(name, value)!
		group := if name == 'repositories' { 'vpac-repositories!' } else { name.all_before('-') }
		key := if name == 'network-connections' { 'parallel' } else { name.all_after('-') }
		rules << '(${name} ${group} ${key})'
		if name != 'repositories' { groups[group] = true }
	}
	for group in groups.keys() {
		vm.eval("(vpac-set! ${group} (vpac-group ${group} '${group}))")!
	}
	vm.eval('(vpac-settings set! ' + rules.join(' ') + ')')!
}

// Group calls in existing Vile files and Scheme overrides share the bindings
// that subsequent assignments read. Run the group's own validation first.
fn update_config_bindings(mut vm scheme.VM, args []scheme.Value) !scheme.Value {
	scheme.check_arity('vpac-update-bindings!', args.len, 2, 2)!
	group := args[0].symbol_name()!
	keys, values := config_keyword_args(group, args[1].list_items()!)!
	if group == 'repo' {
		mut fields := map[string]scheme.Value{}
		for i, key in keys { fields[key] = values[i] }
		kind := fields['type'] or { scheme.string_value('sync') }
		constructor := if kind.as_string()! == 'pkgbuild' {
			'pkgbuild-repo'
		} else {
			'sync-repo'
		}
		usage := fields['usage'] or { scheme.string_value('all') }
		repo := vm.call(vm.lookup(constructor)!, [fields['name'], fields['src'], usage])!
		current := vm.lookup('repositories')!
		mut entries := if current.kind() == .vector {
			current.vector_items()!
		} else {
			current.list_items()!
		}
		entries << repo
		vm.define('repositories', scheme.list(entries))!
		return scheme.nil_value()
	}
	for i, key in keys {
		name := if group == 'network' && key == 'parallel' {
			'network-connections'
		} else {
			'${group}-${key}'
		}
		vm.define(name, values[i])!
	}
	return scheme.nil_value()
}

// Reassigning repositories replaces the ordered set. Keep the previous set if
// a config catches a validation error and continues evaluating.
fn replace_config_repositories(mut vm scheme.VM, args []scheme.Value) !scheme.Value {
	scheme.check_arity('repositories', args.len, 2, 2)!
	value := args[1]
	repos := if value.kind() == .vector { value.vector_items()! } else { value.list_items()! }
	register := vm.lookup('register-repo!')!
	previous := cfg_repos.clone()
	cfg_repos = []CfgRepo{}
	for repo in repos {
		vm.call(register, [repo]) or {
			cfg_repos = previous.clone()
			return err
		}
	}
	vm.define('repositories', value)!
	return scheme.nil_value()
}
