///|
fn ticks(g : @engine.Game, n : Int32) -> Unit {
  for _ in 0..<n {
    @engine.step(g)
  }
}

///|
fn edge(g : @engine.Game, a : Int32, pressed : Int32) -> Unit raise {
  assert_eq(@engine.input(g, a, pressed), 0)
}

///|
test "geometry distinct in every orientation and inverse rotations" {
  for piece in 0..<7 {
    for rotation in 0..<4 {
      let points = @engine.cells(piece, rotation, 3, 8)
      for i in 0..<4 {
        for j in 0..<i {
          assert_true(points[i] != points[j])
        }
      }
    }
    let g = @engine.create(1)
    g.piece = piece
    g.y = 8
    let original = @engine.cells(piece, 0, g.x, g.y)
    for _ in 0..<4 {
      ignore(@engine.rotate(g, 1))
    }
    assert_eq(@engine.cells(piece, g.rotation, g.x, g.y), original)
    ignore(@engine.rotate(g, 1))
    ignore(@engine.rotate(g, -1))
    assert_eq(@engine.cells(piece, g.rotation, g.x, g.y), original)
  }
}

///|
test "piece order and spawn geometry match the versioned rules" {
  let expected = [
    [(0, 1), (1, 1), (2, 1), (3, 1)],
    [(1, 0), (2, 0), (1, 1), (2, 1)],
    [(1, 0), (0, 1), (1, 1), (2, 1)],
    [(1, 0), (2, 0), (0, 1), (1, 1)],
    [(0, 0), (1, 0), (1, 1), (2, 1)],
    [(0, 0), (0, 1), (1, 1), (2, 1)],
    [(2, 0), (0, 1), (1, 1), (2, 1)],
  ]
  for piece in 0..<7 {
    for i in 0..<4 {
      let p = @engine.offset(piece, 0, i)
      assert_eq((p.x, p.y), expected[piece][i])
    }
  }
  let vertical_i = [(2, 0), (2, 1), (2, 2), (2, 3)]
  for i in 0..<4 {
    let p = @engine.offset(0, 1, i)
    assert_eq((p.x, p.y), vertical_i[i])
  }
}

///|
test "walls floor hidden coordinates and blocked rotation are observational" {
  let g = @engine.create(1)
  g.piece = 0
  g.x = 0
  g.y = 22
  assert_false(@engine.shift(g, -1, 0))
  assert_false(@engine.shift(g, 0, 1))
  assert_eq(g.x, 0)
  assert_eq(g.y, 22)
  assert_false(@engine.fits(g, 0, -1, 3))
  assert_false(@engine.fits(g, 0, 7, 3))
  assert_true(@engine.fits(g, 0, 3, 0))
  // Floor kick priority: a vertical I needs the second upward kick.
  assert_true(@engine.rotate(g, 1))
  assert_eq(g.x, 0)
  assert_eq(g.y, 20)
  let g = @engine.create(1)
  g.piece = 2
  g.y = 10
  for y in 7..<15 {
    for x in 0..<10 {
      if !@engine.cells(g.piece, 0, g.x, g.y).contains({ x, y, }) {
        g.board = @rules.with_cell(g.board, x, y)
      }
    }
  }
  g.grounded = 490
  assert_false(@engine.rotate(g, 1))
  assert_eq(g.rotation, 0)
  assert_eq(g.grounded, 490)
  assert_eq(g.resets, 0)
}

///|
test "grounded 490 versus 500 and zero-distance hard drop" {
  let g = @engine.create(1)
  g.y = @engine.landing(g)
  let random = g.random
  ticks(g, 49)
  assert_eq(g.grounded, 490)
  assert_eq(g.random, random)
  ticks(g, 1)
  assert_true(g.random != random)
  assert_eq(g.grounded, 0)
  let g = @engine.create(1)
  g.y = @engine.landing(g)
  let random = g.random
  edge(g, 5, 1)
  ticks(g, 1)
  assert_true(g.random != random)
  assert_eq(g.score, 0)
  assert_eq(g.fall, 0)
}

///|
test "lock reset budget and action before expiry convention" {
  let g = @engine.create(1)
  g.piece = 2
  g.y = @engine.landing(g)
  g.resets = 14
  g.grounded = 490
  edge(g, 0, 1)
  ticks(g, 1)
  assert_eq(g.resets, 15)
  assert_eq(g.grounded, 10)
  g.grounded = 490
  assert_true(@engine.shift(g, 1, 0))
  assert_eq(g.resets, 15)
  assert_eq(g.grounded, 490)
  assert_false(@engine.shift(g, 20, 0))
  assert_eq(g.grounded, 490)
  ticks(g, 1)
  assert_eq(g.grounded, 0)
  let g = @engine.create(1)
  g.piece = 1
  g.y = @engine.landing(g)
  g.grounded = 490
  assert_false(@engine.rotate(g, 1))
  assert_eq(g.grounded, 490)
  assert_eq(g.resets, 0)
}

///|
test "airborne freezes grounded time and budget" {
  let g = @engine.create(1)
  g.piece = 1
  g.x = 3
  g.y = 20
  g.board = @rules.with_cell(g.board, 4, 22)
  g.grounded = 300
  g.resets = 15
  assert_true(@engine.shift(g, 1, 0))
  assert_true(@engine.fits(g, g.rotation, g.x, g.y + 1))
  ticks(g, 5)
  assert_eq(g.grounded, 300)
  assert_eq(g.resets, 15)
}

///|
test "shared fall timer preserves accumulation and soft drop no edge move" {
  let g = @engine.create(1)
  ticks(g, 2)
  assert_eq(g.fall, 20)
  edge(g, 2, 1)
  assert_eq(g.y, 3)
  ticks(g, 1)
  assert_eq(g.y, 4)
  assert_eq(g.fall, 0)
  ticks(g, 2)
  assert_eq(g.y, 4)
  ticks(g, 1)
  assert_eq(g.y, 5)
  edge(g, 2, 0)
  ticks(g, 1)
  assert_eq(g.fall, 10)
  assert_eq(g.score, 0)
}

///|
test "horizontal initial repeat latest held and release cycle" {
  let g = @engine.create(1)
  edge(g, 0, 1)
  ticks(g, 1)
  assert_eq(g.x, 2)
  ticks(g, 14)
  assert_eq(g.x, 2)
  ticks(g, 1)
  assert_eq(g.x, 1)
  ticks(g, 5)
  assert_eq(g.x, 0)
  edge(g, 1, 1)
  ticks(g, 1)
  assert_eq(g.x, 1)
  edge(g, 1, 0)
  ticks(g, 1)
  assert_eq(g.x, 0)
  assert_eq(g.direction, -1)
  assert_eq(g.repeat_time, 0)
}

///|
test "hard drop ends piece processing drains releases and discards rotations" {
  let g = @engine.create(1)
  let (expected_random, _) = @rng.draw(g.random)
  edge(g, 0, 1)
  ticks(g, 1)
  edge(g, 5, 1)
  edge(g, 5, 1)
  edge(g, 3, 1)
  edge(g, 0, 0)
  edge(g, 2, 0)
  ticks(g, 1)
  assert_eq(g.rotation, 0)
  assert_eq(g.x, 3)
  assert_eq(g.y, 3)
  assert_eq(g.fall, 0)
  assert_eq(g.random, expected_random)
  assert_false(g.left)
  assert_false(g.down)
  assert_eq(g.edges.length(), 0)
  ticks(g, 1)
  assert_eq(g.rotation, 0)
}

///|
test "pause is immediate cleanup no timers RNG board or queue advance" {
  let g = @engine.create(1)
  edge(g, 0, 1)
  ticks(g, 1)
  let board = g.board
  let random = g.random
  let queue = g.queue.copy()
  let fall = g.fall
  edge(g, 6, 1)
  ticks(g, 200)
  assert_eq(g.mode, 1)
  assert_eq(g.board, board)
  assert_eq(g.random, random)
  assert_eq(g.queue, queue)
  assert_eq(g.fall, fall)
  assert_false(g.left)
  edge(g, 6, 1)
  assert_eq(g.mode, 0)
  ticks(g, 1)
  assert_eq(g.fall, fall + 10)
  edge(g, 7, 1)
  assert_eq(g.mode, 1)
  edge(g, 8, 1)
  assert_eq(g.mode, 0)
}

///|
test "post-clear hidden row rescue and top-out preserves queue and RNG" {
  let g = @engine.create(1)
  g.piece = 0
  g.x = 3
  g.y = 2
  for x in [0, 1, 2, 7, 8, 9] {
    g.board = @rules.with_cell(g.board, x, 3)
  }
  @engine.lock(g)
  assert_eq(g.mode, 0)
  assert_eq(g.lines, 1)
  assert_eq(g.score, 100)
  let g = @engine.create(1)
  g.board = @rules.with_cell(g.board, 0, 0)
  g.y = @engine.landing(g)
  let queue = g.queue.copy()
  let random = g.random
  @engine.lock(g)
  assert_eq(g.mode, 2)
  assert_eq(g.queue, queue)
  assert_eq(g.random, random)
  ticks(g, 100)
  assert_eq(g.random, random)
  let g = @engine.create(1)
  g.queue[0] = 0
  g.board = @rules.with_cell(g.board, 3, 4)
  g.y = @engine.landing(g)
  let random = g.random
  let queue = g.queue.copy()
  @engine.lock(g)
  assert_eq(g.mode, 2)
  assert_eq(g.queue, queue)
  assert_eq(g.random, random)
}

///|
test "same-seed ordered trace and ghost queries are observational" {
  let a = @engine.create(0x80000001)
  let b = @engine.create(0x80000001)
  for i in 0..<12 {
    let action = i % 6
    edge(a, action, 1)
    edge(b, action, 1)
    ticks(a, 3)
    ignore(@engine.landing(a))
    ignore(@engine.cells(a.piece, a.rotation, a.x, a.y))
    ticks(b, 3)
    edge(a, action, 0)
    edge(b, action, 0)
  }
  assert_eq(a.board, b.board)
  assert_eq(a.score, b.score)
  assert_eq(a.lines, b.lines)
  assert_eq(a.queue, b.queue)
  assert_eq(a.random, b.random)
  assert_eq(
    (a.x, a.y, a.rotation, a.fall, a.grounded, a.resets),
    (b.x, b.y, b.rotation, b.fall, b.grounded, b.resets),
  )
  assert_eq(@engine.input(a, -1, 1), -1)
  assert_eq(@engine.input(a, 0, 2), -1)
}
