///|
test "general compactor may remove all twenty-four rows" {
  let mut b = empty_board()
  for y in 0..<24 {
    for x in 0..<10 {
      b = with_cell(b, x, y)
    }
  }
  assert_false(
    legal(b, [
      { x: 0, y: 0, },
      { x: 1, y: 0, },
      { x: 2, y: 0, },
      { x: 3, y: 0, },
    ]),
  )
  let compact = remove_full(b)
  assert_eq(compact.cleared, 24)
  assert_true(compact.board is End)
  let result = prepend_empty(compact.board, compact.cleared)
  for y in 0..<24 {
    for x in 0..<10 {
      assert_eq(cell(result, x, y), 0)
    }
  }
}
