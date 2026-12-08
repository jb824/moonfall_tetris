///|
fn direction_edge(g : Game, action : Int32, pressed : Bool, act : Bool) -> Bool {
  let previous = if action == 0 { g.left } else { g.right }
  if previous == pressed {
    return false
  }
  if action == 0 {
    g.left = pressed
  } else {
    g.right = pressed
  }
  let direction = if pressed {
    if action == 0 {
      -1
    } else {
      1
    }
  } else if g.left {
    -1
  } else if g.right {
    1
  } else {
    0
  }
  if direction != g.direction || pressed {
    g.direction = direction
    g.repeat_time = 0
    g.repeated = false
    if act && direction != 0 {
      ignore(shift(g, direction, 0))
    }
    return true
  }
  false
}

///|
pub fn step(g : Game) -> Unit {
  if g.mode != 0 {
    return
  }
  let edges = g.edges.copy()
  g.edges.clear()
  let mut ended = false
  let mut fresh_direction = false
  for edge in edges {
    let (action, pressed) = edge
    if action == 0 || action == 1 {
      if direction_edge(g, action, pressed, !ended) {
        fresh_direction = true
      }
    } else if action == 2 {
      g.down = pressed
    } else if pressed && !ended {
      if action == 3 {
        ignore(rotate(g, 1))
      } else if action == 4 {
        ignore(rotate(g, -1))
      } else if action == 5 {
        g.y = landing(g)
        lock(g)
        ended = true
      }
    }
  }
  if g.mode != 0 {
    clear_inputs(g)
    return
  }
  if ended {
    return
  }
  if g.direction != 0 && !fresh_direction {
    g.repeat_time += 10
    let interval = if g.repeated { 50 } else { 150 }
    if g.repeat_time >= interval {
      ignore(shift(g, g.direction, 0))
      g.repeat_time = 0
      g.repeated = true
    }
  }
  let gravity = @rules.gravity(@rules.level(g.lines))
  let interval = if g.down { 30 } else { gravity }
  g.fall += 10
  if g.fall >= interval {
    ignore(shift(g, 0, 1))
    g.fall = 0
  }
  if !fits(g, g.rotation, g.x, g.y + 1) {
    g.grounded += 10
    if g.grounded >= 500 {
      lock(g)
    }
  }
}
