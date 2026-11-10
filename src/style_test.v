module main

import term

fn test_color_flag() {
	old := color_flag
	defer { color_flag = old }

	color_flag = 'always'
	assert color_on(false) && color_on(true)
	assert heading('x') == term.bold('x')
	assert erole('old', 'x') == term.red('x')
	assert warning('w').contains('\x1b[')
	assert q_no_yes() == '[y/' + term.bold('N') + ']'

	color_flag = 'never'
	assert !color_on(false) && !color_on(true)
	assert heading('x') == 'x'
	assert version_style('1.0-1') == '1.0-1'
	assert erole('old', 'x') == 'x'
	assert warning('w') == 'warning: w'
	assert q_yes_no() == '[Y/n]'
	assert error_text('e') == 'error: e'
}
