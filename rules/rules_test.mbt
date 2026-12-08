///|
test "all score entries and twenty multipliers" {
  let bases = [0, 100, 300, 500, 800]
  for k in 0..<5 {
    for lv in 1..<=20 {
      assert_eq(@rules.score_award(k, lv), bases[k] * lv)
    }
  }
}

///|
test "threshold intervals @rules.gravity and counter caps" {
  for n in [0, 9, 10, 19, 20, 189, 190, 199, 1000000000] {
    let lv = @rules.level(n)
    assert_eq(lv, 1 + (n / 10).min(19))
    assert_eq(@rules.gravity(lv), (1000 - 50 * (lv - 1)).max(80))
  }
  for lv in 1..<20 {
    assert_true(@rules.gravity(lv) > @rules.gravity(lv + 1))
  }
  assert_eq(@rules.saturating_add(1999999999, 16000, 2000000000), 2000000000)
  assert_eq(@rules.saturating_add(999999999, 4, 1000000000), 1000000000)
  assert_eq(@rules.saturating_add(0, 0, 0), 0)
}

///|
fn count_board(b : @rules.Board) -> Int32 {
  let mut total = 0
  for y in 0..<24 {
    for x in 0..<10 {
      if @rules.cell(b, x, y) > 0 {
        total += 1
      }
    }
  }
  total
}

///|
test "@rules.legal locks clear zero through four preserve dimensions and conserve cells" {
  let points : Array[@rules.Cell] = [
    { x: 9, y: 20, },
    { x: 9, y: 21, },
    { x: 9, y: 22, },
    { x: 9, y: 23, },
  ]
  for k in 0..<=4 {
    let mut b = @rules.empty_board()
    for y in (24 - k)..<24 {
      for x in 0..<9 {
        b = @rules.with_cell(b, x, y, color=7)
      }
    }
    assert_true(@rules.legal(b, points))
    let result = @rules.settle(b, points, 0, 0, color=2).unwrap()
    assert_eq(result.cleared, k)
    assert_eq(result.lines, k)
    assert_eq(result.score, [0, 100, 300, 500, 800][k])
    assert_eq(count_board(result.board), count_board(b) + 4 - 10 * k)
    for y in 0..<k {
      for x in 0..<10 {
        assert_eq(@rules.cell(result.board, x, y), 0)
      }
    }
    assert_eq(@rules.cell(result.board, -1, 0), -1)
    assert_eq(@rules.cell(result.board, 0, 24), -1)
  }
}

///|
test "separated row clears preserve survivor colors and order" {
  let mut b = @rules.empty_board()
  for y in [20, 22] {
    for x in 0..<9 {
      b = @rules.with_cell(b, x, y, color=4)
    }
  }
  b = @rules.with_cell(b, 0, 21, color=5)
  b = @rules.with_cell(b, 1, 23, color=6)
  let result = @rules.settle(
    b,
    [{ x: 9, y: 20, }, { x: 9, y: 21, }, { x: 9, y: 22, }, { x: 9, y: 23, }],
    0,
    9,
  ).unwrap()
  assert_eq(result.cleared, 2)
  assert_eq(result.score, 300)
  assert_eq(result.lines, 11)
  assert_eq(@rules.level(result.lines), 2)
  assert_eq(@rules.cell(result.board, 0, 22), 5)
  assert_eq(@rules.cell(result.board, 1, 23), 6)
  assert_eq(@rules.cell(result.board, 9, 22), 1)
  assert_eq(@rules.cell(result.board, 9, 23), 1)
}

///|
test "settlement uses pre-clear @rules.level and rejects invalid boundary values" {
  for
    (lines, k, award, next_lines, next_level, interval) in [
      (0, 0, 0, 0, 1, 1000),
      (9, 1, 100, 10, 2, 950),
      (8, 4, 800, 12, 2, 950),
      (19, 4, 1600, 23, 3, 900),
      (189, 1, 1900, 190, 20, 80),
    ] {
    let mut b = @rules.empty_board()
    for y in (24 - k)..<24 {
      for x in 0..<9 {
        b = @rules.with_cell(b, x, y)
      }
    }
    let result = @rules.settle(
      b,
      [{ x: 9, y: 20, }, { x: 9, y: 21, }, { x: 9, y: 22, }, { x: 9, y: 23, }],
      0,
      lines,
    ).unwrap()
    assert_eq(result.score, award)
    assert_eq(result.lines, next_lines)
    assert_eq(@rules.level(result.lines), next_level)
    assert_eq(@rules.gravity(next_level), interval)
  }
  let b = @rules.empty_board()
  let p : Array[@rules.Cell] = [
    { x: 0, y: 0, },
    { x: 1, y: 0, },
    { x: 2, y: 0, },
    { x: 3, y: 0, },
  ]
  assert_true(@rules.settle(b, p, -1, 0) is None)
  assert_true(@rules.settle(b, p, 0, 1000000001) is None)
  assert_true(@rules.settle(b, p, 0, 0, color=8) is None)
  assert_false(
    @rules.legal(b, [
      { x: 0, y: 0, },
      { x: 0, y: 0, },
      { x: 2, y: 0, },
      { x: 3, y: 0, },
    ]),
  )
  assert_false(
    @rules.legal(b, [
      { x: 0, y: 0, },
      { x: 1, y: 0, },
      { x: 2, y: 0, },
      { x: 10, y: 0, },
    ]),
  )
  assert_false(@rules.legal(b, []))
}

///|
test "settlement saturates both actual counters without overflow" {
  let mut b = @rules.empty_board()
  for y in 20..<24 {
    for x in 0..<9 {
      b = @rules.with_cell(b, x, y)
    }
  }
  let result = @rules.settle(
    b,
    [{ x: 9, y: 20, }, { x: 9, y: 21, }, { x: 9, y: 22, }, { x: 9, y: 23, }],
    1999999999,
    999999999,
  ).unwrap()
  assert_eq(result.cleared, 4)
  assert_eq(result.score, 2000000000)
  assert_eq(result.lines, 1000000000)
  assert_eq(@rules.level(result.lines), 20)
}
