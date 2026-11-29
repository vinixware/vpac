module vmakepkg

import vile.scheme

// all three recipe formats use the same metadata fields.
pub struct PackageMeta {
	values map[string]scheme.Value
}

pub fn (m PackageMeta) has(key string) bool {
	return key in m.values
}

pub fn (m PackageMeta) get(key string) scheme.Value {
	return m.values[key]
}

fn package_meta(value scheme.Value) !PackageMeta {
	fields := value.record_fields()!
	if fields.len != 2 { return error('pkgbuild: invalid metadata record') }
	keys := fields[0].vector_items()!
	values := fields[1].vector_items()!
	if keys.len != values.len {
		return error('pkgbuild: metadata keys and values differ in length')
	}
	mut result := map[string]scheme.Value{}
	for i, key in keys {
		name := key.as_string()!
		if name in result { return error('pkgbuild #:${name} is set twice') }
		result[name] = values[i]
	}
	for name in ['name', 'pkgname', 'pkgver', 'pkgrel', 'pkgdesc', 'arch', 'package'] {
		if name !in result { return error('pkgbuild: #:${name} is required') }
	}
	if recipe_items_of(result['pkgname'], 'pkgname')!.len == 0 {
		return error('pkgbuild #:pkgname must not be empty')
	}
	return PackageMeta{ values: result }
}
