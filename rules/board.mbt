///|
#derive(Debug, Eq)
pub(all) struct Cell {
  x : Int32
  y : Int32
}

///|
#derive(Debug, Eq)
struct Row {
  a : Int32
  b : Int32
  c : Int32
  d : Int32
  e : Int32
  f : Int32
  g : Int32
  h : Int32
  i : Int32
  j : Int32
}

///|
#derive(Debug, Eq)
pub enum Board {
  End
  Rows(Row, Board)
}

///|
pub(all) struct Settlement {
  board : Board
  score : Int32
  lines : Int32
  cleared : Int32
}

///|
fn empty_row() -> Row where {
  proof_ensure: r => row_inv(r) && row_count(r) == 0 && !row_full(r),
} {
  { a: 0, b: 0, c: 0, d: 0, e: 0, f: 0, g: 0, h: 0, i: 0, j: 0, }
}

///|
fn row_get(
  r : Row,
  x : Int32,
) -> Int32 where {
  proof_require: 0 <= x && x < 10,
  proof_ensure: result => result == row_cell(r, x),
} {
  if x == 0 {
    r.a
  } else if x == 1 {
    r.b
  } else if x == 2 {
    r.c
  } else if x == 3 {
    r.d
  } else if x == 4 {
    r.e
  } else if x == 5 {
    r.f
  } else if x == 6 {
    r.g
  } else if x == 7 {
    r.h
  } else if x == 8 {
    r.i
  } else {
    r.j
  }
}

///|
fn is_full(
  r : Row,
) -> Bool where {
  proof_ensure: result => result == row_full(r),
} {
  r.a > 0 &&
  r.b > 0 &&
  r.c > 0 &&
  r.d > 0 &&
  r.e > 0 &&
  r.f > 0 &&
  r.g > 0 &&
  r.h > 0 &&
  r.i > 0 &&
  r.j > 0
}

///|
fn row_put(
  r : Row,
  x : Int32,
  color : Int32,
) -> Row where {
  proof_require: row_inv(r) &&
  0 <= x &&
  x < 10 &&
  row_cell(r, x) == 0 &&
  1 <= color &&
  color <= 7,
  proof_ensure: result => {
    row_inv(result) &&
    row_count(result) == row_count(r) + 1 &&
    (∀ q : Int32,
      0 <= q && q < 10 → row_cell(result, q) == pick_cell(r, q, x, color))
  },
} {
  {
    a: if x == 0 {
      color
    } else {
      r.a
    },
    b: if x == 1 {
      color
    } else {
      r.b
    },
    c: if x == 2 {
      color
    } else {
      r.c
    },
    d: if x == 3 {
      color
    } else {
      r.d
    },
    e: if x == 4 {
      color
    } else {
      r.e
    },
    f: if x == 5 {
      color
    } else {
      r.f
    },
    g: if x == 6 {
      color
    } else {
      r.g
    },
    h: if x == 7 {
      color
    } else {
      r.h
    },
    i: if x == 8 {
      color
    } else {
      r.i
    },
    j: if x == 9 {
      color
    } else {
      r.j
    },
  }
}

///|
fn make_rows(
  n : Int32,
) -> Board where {
  proof_require: 0 <= n && n <= 24,
  proof_decrease: n,
  proof_ensure: result => {
    board_inv(result) &&
    height(result) == n &&
    occupied(result) == 0 &&
    full_count(result) == 0
  },
} {
  if n == 0 {
    End
  } else {
    Rows(empty_row(), make_rows(n - 1))
  }
}

///|
pub fn empty_board() -> Board {
  make_rows(24)
}

///|
fn get_at(
  b : Board,
  x : Int32,
  y : Int32,
) -> Int32 where {
  proof_require: 0 <= x && x < 10 && 0 <= y && y < height(b),
  proof_decrease: b,
  proof_ensure: result => result == board_cell(b, x, y),
} {
  match b {
    End => -1
    Rows(row, tail) =>
      if y == 0 {
        proof_assert board_cell(b, x, y) == row_cell(row, x)
        let value = row_get(row, x)
        proof_assert value == board_cell(b, x, y)
        value
      } else {
        proof_assert board_cell(b, x, y) == board_cell(tail, x, y - 1)
        let value = get_at(tail, x, y - 1)
        proof_assert value == board_cell(b, x, y)
        value
      }
  }
}

///|
pub fn cell(board : Board, x : Int32, y : Int32) -> Int32 {
  if x < 0 || x >= 10 || y < 0 || y >= 24 {
    -1
  } else {
    get_at(board, x, y)
  }
}

///|
fn put_at(
  b : Board,
  x : Int32,
  y : Int32,
  color : Int32,
) -> Board where {
  proof_require: board_inv(b) &&
  0 <= x &&
  x < 10 &&
  0 <= y &&
  y < height(b) &&
  board_cell(b, x, y) == 0 &&
  1 <= color &&
  color <= 7,
  proof_decrease: b,
  proof_ensure: result => {
    board_inv(result) &&
    height(result) == height(b) &&
    occupied(result) == occupied(b) + 1 &&
    full_count(result) <= full_count(b) + 1 &&
    (∀ qx : Int32,
      ∀ qy : Int32,
        0 <= qx && qx < 10 && 0 <= qy && qy < height(b) →
        board_cell(result, qx, qy) == pick_board(b, qx, qy, x, y, color))
  },
} {
  match b {
    End => End
    Rows(row, tail) =>
      if y == 0 {
        proof_assert row_cell(row, x) == 0
        let result = Rows(row_put(row, x, color), tail)
        proof_assert board_inv(result)
        proof_assert height(result) == height(b)
        proof_assert occupied(result) == occupied(b) + 1
        proof_assert full_count(result) <= full_count(b) + 1
        proof_assert ∀ qx : Int32,
          ∀ qy : Int32,
            0 <= qx && qx < 10 && 0 <= qy && qy < height(b) →
            board_cell(result, qx, qy) == pick_board(b, qx, qy, x, y, color)
        result
      } else {
        proof_assert board_cell(tail, x, y - 1) == 0
        let result = Rows(row, put_at(tail, x, y - 1, color))
        proof_assert board_inv(result)
        proof_assert height(result) == height(b)
        proof_assert occupied(result) == occupied(b) + 1
        proof_assert full_count(result) <= full_count(b) + 1
        proof_assert ∀ qx : Int32,
          ∀ qy : Int32,
            0 <= qx && qx < 10 && 0 <= qy && qy < height(b) →
            board_cell(result, qx, qy) == pick_board(b, qx, qy, x, y, color)
        result
      }
  }
}

///|
pub fn with_cell(
  board : Board,
  x : Int32,
  y : Int32,
  color~ : Int32 = 1,
) -> Board {
  if x < 0 ||
    x >= 10 ||
    y < 0 ||
    y >= 24 ||
    color < 1 ||
    color > 7 ||
    cell(board, x, y) != 0 {
    board
  } else {
    put_at(board, x, y, color)
  }
}

///|
priv struct Compact {
  board : Board
  cleared : Int32
}

///|
fn remove_full(
  b : Board,
) -> Compact where {
  proof_require: board_inv(b),
  proof_decrease: b,
  proof_ensure: result => {
    board_inv(result.board) &&
    board_eq(result.board, survivors(b)) &&
    0 <= result.cleared &&
    result.cleared <= height(b) &&
    result.cleared == full_count(b) &&
    height(result.board) + result.cleared == height(b) &&
    full_count(result.board) == 0 &&
    occupied(result.board) == occupied(b) - 10 * result.cleared
  },
} {
  match b {
    End => { board: End, cleared: 0, }
    Rows(row, tail) => {
      let rest = remove_full(tail)
      if is_full(row) {
        proof_assert row_count(row) == 10
        { board: rest.board, cleared: rest.cleared + 1, }
      } else {
        { board: Rows(row, rest.board), cleared: rest.cleared, }
      }
    }
  }
}

///|
fn prepend_empty(
  b : Board,
  n : Int32,
) -> Board where {
  proof_require: board_inv(b) && 0 <= n && height(b) + n <= 24,
  proof_decrease: n,
  proof_ensure: result => {
    board_inv(result) &&
    height(result) == height(b) + n &&
    full_count(result) == full_count(b) &&
    occupied(result) == occupied(b) &&
    empty_prefix(result, n) &&
    shifted_survivors(b, result, n)
  },
} {
  if n == 0 {
    proof_assert empty_prefix(b, n)
    proof_assert shifted_survivors(b, b, n)
    b
  } else {
    let result = Rows(empty_row(), prepend_empty(b, n - 1))
    proof_assert board_inv(result)
    proof_assert height(result) == height(b) + n
    proof_assert full_count(result) == full_count(b)
    proof_assert occupied(result) == occupied(b)
    proof_assert empty_prefix(result, n)
    proof_assert shifted_survivors(b, result, n)
    result
  }
}

///|
fn settle_kernel(
  b : Board,
  p : Cell,
  q : Cell,
  r : Cell,
  s : Cell,
  score : Int32,
  lines : Int32,
  color : Int32,
) -> Settlement where {
  proof_require: settle_pre(b, p, q, r, s, score, lines, color),
  proof_ensure: result => settle_post(b, score, lines, result),
} {
  let a = put_at(b, p.x, p.y, color)
  let a = put_at(a, q.x, q.y, color)
  let a = put_at(a, r.x, r.y, color)
  let a = put_at(a, s.x, s.y, color)
  proof_assert inserted_points(b, a, p, q, r, s, color)
  proof_assert full_count(a) <= 4
  proof_assert occupied(a) == occupied(b) + 4
  let compact = remove_full(a)
  proof_assert compact.cleared == full_count(a)
  proof_assert board_eq(compact.board, survivors(a))
  proof_assert 0 <= compact.cleared && compact.cleared <= 4
  let board = prepend_empty(compact.board, compact.cleared)
  proof_assert empty_prefix(board, compact.cleared)
  proof_assert shifted_survivors(compact.board, board, compact.cleared)
  let old_level = level(lines)
  proof_assert 1 <= old_level && old_level <= 20
  let award = score_award(compact.cleared, old_level)
  proof_assert award == base_model(compact.cleared) * level_model(lines)
  {
    board,
    score: saturating_add(score, award, 2000000000),
    lines: saturating_add(lines, compact.cleared, 1000000000),
    cleared: compact.cleared,
  }
}

///|
pub fn legal(board : Board, cells : Array[Cell]) -> Bool {
  if cells.length() != 4 || count_full(board) != 0 {
    return false
  }
  for i in 0..<4 {
    let p = cells[i]
    if cell(board, p.x, p.y) != 0 {
      return false
    }
    for j in 0..<i {
      if p == cells[j] {
        return false
      }
    }
  }
  true
}

///|
pub fn settle(
  board : Board,
  cells : Array[Cell],
  score : Int32,
  lines : Int32,
  color~ : Int32 = 1,
) -> Settlement? {
  if score < 0 ||
    score > 2000000000 ||
    lines < 0 ||
    lines > 1000000000 ||
    color < 1 ||
    color > 7 ||
    !legal(board, cells) {
    return None
  }
  // The immutable board constructors are private; public mutations preserve dimensions and values.
  if count_full(board) != 0 {
    return None
  }
  Some(
    settle_kernel(
      board,
      cells[0],
      cells[1],
      cells[2],
      cells[3],
      score,
      lines,
      color,
    ),
  )
}

///|
fn count_full(b : Board) -> Int32 {
  match b {
    End => 0
    Rows(r, tail) => (if is_full(r) { 1 } else { 0 }) + count_full(tail)
  }
}

///|
#proof_pure
fn choose_int(condition : Bool, a : Int32, b : Int32) -> Int32 {
  if condition {
    a
  } else {
    b
  }
}

///|
#proof_pure
fn choose_board(condition : Bool, a : Board, b : Board) -> Board {
  if condition {
    a
  } else {
    b
  }
}
