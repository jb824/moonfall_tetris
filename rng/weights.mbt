///|
/// Immutable positive ticket weights in piece order I, O, T, S, Z, J, L.
#derive(Debug, Eq)
pub(all) struct Weights {
  i : Int32
  o : Int32
  t : Int32
  s : Int32
  z : Int32
  j : Int32
  l : Int32
}

///|
pub fn default_weights() -> Weights where {
  proof_ensure: w => weights_inv(w) && model_total(w) == 8,
} {
  { i: 1, o: 1, t: 2, s: 1, z: 1, j: 1, l: 1, }
}

///|
pub fn valid_weights(
  w : Weights,
) -> Bool where {
  proof_ensure: result => result == weights_inv(w),
} {
  w.i > 0 &&
  w.i <= 65535 &&
  w.o > 0 &&
  w.o <= 65535 &&
  w.t > 0 &&
  w.t <= 65535 &&
  w.s > 0 &&
  w.s <= 65535 &&
  w.z > 0 &&
  w.z <= 65535 &&
  w.j > 0 &&
  w.j <= 65535 &&
  w.l > 0 &&
  w.l <= 65535 &&
  w.i + w.o + w.t + w.s + w.z + w.j + w.l <= 65535
}

///|
pub fn weights_from_array(values : Array[Int32]) -> Weights? {
  if values.length() != 7 {
    return None
  }
  let w = {
    i: values[0],
    o: values[1],
    t: values[2],
    s: values[3],
    z: values[4],
    j: values[5],
    l: values[6],
  }
  if valid_weights(w) {
    Some(w)
  } else {
    None
  }
}

///|
pub fn total(
  w : Weights,
) -> Int32 where {
  proof_require: weights_inv(w),
  proof_ensure: result => {
    result == model_total(w) && 1 <= result && result <= 65535
  },
} {
  w.i + w.o + w.t + w.s + w.z + w.j + w.l
}

///|
/// P08: exactly one cumulative interval contains every valid ticket.
pub fn select_weighted(
  w : Weights,
  ticket : Int32,
) -> Int32 where {
  proof_require: weights_inv(w),
  proof_require: 0 <= ticket && ticket < model_total(w),
  proof_ensure: result => selection_post(w, ticket, result),
  proof_ensure: result => 0 <= result && result <= 6,
} {
  if ticket < w.i {
    0
  } else if ticket < w.i + w.o {
    1
  } else if ticket < w.i + w.o + w.t {
    2
  } else if ticket < w.i + w.o + w.t + w.s {
    3
  } else if ticket < w.i + w.o + w.t + w.s + w.z {
    4
  } else if ticket < w.i + w.o + w.t + w.s + w.z + w.j {
    5
  } else {
    6
  }
}

///|
/// Invalid tickets return -1; valid tickets use the fixed v1 weight table.
pub fn select(ticket : Int32) -> Int32 {
  if ticket < 0 || ticket >= 8 {
    -1
  } else {
    select_weighted(default_weights(), ticket)
  }
}
