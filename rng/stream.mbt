///|
pub fn normalize(seed : UInt32) -> UInt32 {
  if seed == 0 {
    0x6D2B79F5
  } else {
    seed
  }
}

///|
/// Raw Xorshift32; its zero input is a fixed point. Use normalize at reset.
pub fn next(state : UInt32) -> UInt32 {
  let a = state ^ (state << 13)
  let b = a ^ (a >> 17)
  b ^ (b << 5)
}

///|
/// Returns a ticket or rejects the raw word. Zero is outside the stream domain.
pub fn reduce_word(word : UInt32, width : Int32) -> Int32? {
  if word == 0 || width < 1 || width > 65535 {
    return None
  }
  let w = width.to_uint64()
  let domain : UInt64 = 4294967295
  let u = word.to_uint64() - 1
  let limit = domain - domain % w
  if u >= limit {
    None
  } else {
    Some((u % w).to_int())
  }
}

///|
pub fn draw_weighted(state : UInt32, weights : Weights) -> (UInt32, Int32)? {
  if !valid_weights(weights) {
    return None
  }
  let width = total(weights)
  for current = normalize(state) {
    let word = next(current)
    match reduce_word(word, width) {
      Some(ticket) => return Some((word, select_weighted(weights, ticket)))
      None => continue word
    }
  }
}

///|
pub fn draw(state : UInt32) -> (UInt32, Int32) {
  // The default weights are fixed and valid for the entire game.
  match draw_weighted(state, default_weights()) {
    Some(result) => result
    None => abort("invalid default weights")
  }
}
