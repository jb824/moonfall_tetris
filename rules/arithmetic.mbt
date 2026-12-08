///|
pub fn score_award(
  cleared : Int32,
  old_level : Int32,
) -> Int32 where {
  proof_require: 0 <= cleared &&
  cleared <= 4 &&
  1 <= old_level &&
  old_level <= 20,
  proof_ensure: result => award_post(cleared, old_level, result),
} {
  let base = if cleared == 0 {
    0
  } else if cleared == 1 {
    100
  } else if cleared == 2 {
    300
  } else if cleared == 3 {
    500
  } else {
    800
  }
  proof_assert 0 <= base && base <= 800
  proof_assert 0 <= base * old_level && base * old_level <= 16000
  base * old_level
}

///|
pub fn saturating_add(
  previous : Int32,
  delta : Int32,
  cap : Int32,
) -> Int32 where {
  proof_require: 0 <= previous &&
  previous <= cap &&
  0 <= delta &&
  delta <= cap &&
  cap <= 2000000000,
  proof_ensure: result => saturation_post(previous, delta, cap, result),
} {
  proof_assert 0 <= cap - delta && cap - delta <= 2000000000
  if previous > cap - delta {
    cap
  } else {
    proof_assert 0 <= previous + delta && previous + delta <= cap
    previous + delta
  }
}

///|
pub fn level(
  lines : Int32,
) -> Int32 where {
  proof_require: 0 <= lines && lines <= 1000000000,
  proof_ensure: result => level_post(lines, result),
} {
  if lines >= 190 {
    20
  } else {
    proof_assert 0 <= lines / 10 && lines / 10 <= 18
    1 + lines / 10
  }
}

///|
pub fn gravity(
  level : Int32,
) -> Int32 where {
  proof_require: 1 <= level && level <= 20,
  proof_ensure: result => gravity_post(level, result),
} {
  proof_assert 0 <= level - 1 && level - 1 <= 19
  proof_assert 0 <= 50 * (level - 1) && 50 * (level - 1) <= 950
  let interval = 1000 - 50 * (level - 1)
  proof_assert 50 <= interval && interval <= 1000
  if interval < 80 {
    80
  } else {
    interval
  }
}
