///|
test "release ordinary-input replay clears twelve rows and crosses level threshold" {
  // fixtures/replay.json. Each tuple is clockwise rotations, target origin x.
  // No board/counter/pose mutation: every action enters the ordinary input queue.
  let placements = [
    (0, 0),
    (0, 4),
    (1, 6),
    (0, 0),
    (1, 7),
    (0, 4),
    (0, 0),
    (0, 3),
    (1, 6),
    (3, 5),
    (1, -1),
    (1, 2),
    (0, 7),
    (1, 1),
    (0, 4),
    (1, 5),
    (3, 0),
    (2, 4),
    (1, 0),
    (1, 1),
    (1, 7),
    (1, 7),
    (1, -1),
    (0, 4),
    (0, 6),
    (1, -2),
    (1, 3),
    (1, 0),
    (2, 5),
    (0, 1),
    (3, 8),
    (2, 5),
    (1, 1),
  ]
  let g = @engine.create(1)
  for index, placement in placements {
    let (rotations, x) = placement
    for _ in 0..<rotations {
      assert_eq(@engine.input(g, 3, 1), 0)
      @engine.step(g)
    }
    let dx = x - g.x
    let action = if dx < 0 { 0 } else { 1 }
    for _ in 0..<dx.abs() {
      assert_eq(@engine.input(g, action, 1), 0)
      assert_eq(@engine.input(g, action, 0), 0)
      @engine.step(g)
    }
    assert_eq(g.x, x)
    assert_eq(@engine.input(g, 5, 1), 0)
    @engine.step(g)
    assert_eq(g.mode, 0)
    if index == 4 {
      assert_eq(g.lines, 1)
      assert_eq(g.score, 100)
    }
    if index == 29 {
      assert_eq(g.lines, 9)
      assert_eq(g.score, 1000)
      assert_eq(@rules.level(g.lines), 1)
    }
    if index == 30 {
      assert_eq(g.lines, 10)
      assert_eq(g.score, 1100)
      assert_eq(@rules.level(g.lines), 2)
      assert_eq(@rules.gravity(@rules.level(g.lines)), 950)
    }
  }
  assert_eq(g.lines, 12)
  assert_eq(g.score, 1500)
  assert_eq(g.piece, 6)
  assert_eq(g.random, 832402814U)
  assert_eq(g.queue, [6, 2, 1, 1, 4])
  assert_eq((g.x, g.y, g.rotation), (3, 3, 0))
  assert_eq((g.fall, g.grounded, g.resets), (0, 0, 0))
  assert_false(g.left || g.right || g.down)
  // Independent retained final board; all other rows are empty.
  for y in 0..<21 {
    for x in 0..<10 {
      assert_eq(@rules.cell(g.board, x, y), 0)
    }
  }
  let bottom = [
    [0, 0, 0, 1, 0, 0, 0, 0, 0, 0],
    [1, 0, 0, 1, 0, 0, 0, 0, 0, 6],
    [1, 5, 5, 1, 0, 3, 3, 3, 0, 6],
  ]
  for row in 0..<3 {
    for x in 0..<10 {
      assert_eq(@rules.cell(g.board, x, 21 + row), bottom[row][x])
    }
  }
}
