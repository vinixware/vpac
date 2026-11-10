module main

struct LevelCase {
	c    ConfigVerify
	db   int
	file int
}

fn test_verify_levels() {
	for t in [
		LevelCase{ConfigVerify{}, 0, 0},
		LevelCase{ConfigVerify{
			checksums_level: 1
		}, 0, 1},
		LevelCase{ConfigVerify{
			checksums: true
		}, 0, 1},
		LevelCase{ConfigVerify{
			checksums_level: 2
		}, 0, 2},
		LevelCase{ConfigVerify{
			full: true
		}, 0, 2},
		// more letters are the deepest level, as pacman's -kkk is -kk
		LevelCase{ConfigVerify{
			checksums_level: 3
		}, 0, 2},
		LevelCase{ConfigVerify{
			checksums: true
			full:      true
		}, 0, 2},
		LevelCase{ConfigVerify{
			db: true
		}, 1, 0},
		LevelCase{ConfigVerify{
			db_level: 2
		}, 2, 0},
		LevelCase{ConfigVerify{
			db_level: 4
		}, 2, 0},
	] {
		db, file := verify_levels(t.c)
		assert db == t.db && file == t.file, '${t.c}'
	}
}
