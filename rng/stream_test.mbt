///|
test "Xorshift32 seed one independent golden words, tickets and pieces" {
  let words : Array[UInt32] = [
    270369, 67634689, 2647435461, 307599695, 2398689233, 745495504, 632435482, 435756210,
    2005365029, 2916098932,
  ]
  let tickets = [0, 0, 4, 6, 0, 7, 1, 1, 4, 3]
  let pieces = [0, 0, 3, 5, 0, 6, 1, 1, 3, 2]
  for i = 0, state = 1U; i < words.length(); {
    let word = @rng.next(state)
    assert_eq(word, words[i])
    assert_eq(@rng.reduce_word(word, 8), Some(tickets[i]))
    let (draw_state, piece) = @rng.draw(state)
    assert_eq(draw_state, word)
    assert_eq(piece, pieces[i])
    continue i + 1, word
  }
}

///|
test "zero normalization and high-bit seeds" {
  assert_eq(@rng.normalize(0), 0x6D2B79F5)
  assert_eq(@rng.normalize(0x80000000), 0x80000000)
  assert_eq(@rng.normalize(0xFFFFFFFF), 0xFFFFFFFF)
  assert_eq(@rng.next(0), 0)
  assert_eq(@rng.next(0x80000000), 0x80084000)
  assert_eq(@rng.next(0xFFFFFFFF), 253983)
  assert_eq(@rng.draw(0), @rng.draw(0x6D2B79F5))
}

///|
test "domain rejection boundaries, including rejected then accepted stream" {
  // u = word-1, limit=4294967288. Last accepted u is limit-1.
  assert_eq(@rng.reduce_word(4294967288, 8), Some(7))
  assert_eq(@rng.reduce_word(4294967289, 8), None)
  assert_eq(@rng.reduce_word(4294967295, 8), None)
  assert_eq(@rng.reduce_word(0, 8), None)
  assert_eq(@rng.reduce_word(1, 0), None)
  assert_eq(@rng.reduce_word(1, 65536), None)
  assert_eq(@rng.reduce_word(4294967295, 1), Some(0))
  // This seed is the inverse-Xorshift image of rejected word 0xFFFFFFFF.
  let seed = 1584200935U
  assert_eq(@rng.next(seed), 0xFFFFFFFF)
  let (state, piece) = @rng.draw(seed)
  assert_eq(state, 253983U)
  assert_eq(piece, 5)
}

///|
test "all default ticket intervals and invalid input" {
  let expected = [0, 1, 2, 2, 3, 4, 5, 6]
  for ticket in 0..<8 {
    assert_eq(@rng.select(ticket), expected[ticket])
  }
  assert_eq(@rng.select(-1), -1)
  assert_eq(@rng.select(8), -1)
}

///|
test "custom weights validate length positivity total and every boundary" {
  assert_eq(@rng.weights_from_array([]), None)
  assert_eq(@rng.weights_from_array([1, 1, 1, 1, 1, 1]), None)
  assert_eq(@rng.weights_from_array([1, 1, 1, 1, 1, 1, 1, 1]), None)
  assert_eq(@rng.weights_from_array([0, 1, 1, 1, 1, 1, 1]), None)
  assert_eq(@rng.weights_from_array([-1, 1, 1, 1, 1, 1, 1]), None)
  assert_eq(@rng.weights_from_array([2147483647, 1, 1, 1, 1, 1, 1]), None)
  assert_eq(@rng.weights_from_array([65535, 1, 1, 1, 1, 1, 1]), None)
  let weights = @rng.weights_from_array([2, 3, 1, 4, 2, 1, 5]).unwrap()
  assert_eq(@rng.total(weights), 18)
  let expected = [0, 0, 1, 1, 1, 2, 3, 3, 3, 3, 4, 4, 5, 6, 6, 6, 6, 6]
  for ticket in 0..<18 {
    assert_eq(@rng.select_weighted(weights, ticket), expected[ticket])
  }
  let cap = @rng.weights_from_array([65529, 1, 1, 1, 1, 1, 1]).unwrap()
  assert_eq(@rng.total(cap), 65535)
  assert_eq(@rng.select_weighted(cap, 65534), 6)
}
