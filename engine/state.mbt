///|
pub(all) struct Game {
  mut board : @rules.Board
  mut piece : Int32
  mut rotation : Int32
  mut x : Int32
  mut y : Int32
  queue : Array[Int32]
  seed : UInt32
  mut random : UInt32
  mut score : Int32
  mut lines : Int32
  mut mode : Int32
  mut fall : Int32
  mut grounded : Int32
  mut resets : Int32
  mut left : Bool
  mut right : Bool
  mut down : Bool
  mut direction : Int32
  mut repeat_time : Int32
  mut repeated : Bool
  edges : Array[(Int32, Bool)]
}

///|
pub fn create(seed : UInt32) -> Game {
  let seed = @rng.normalize(seed)
  let (random, piece) = @rng.draw(seed)
  let queue = []
  let random = for i = 0, random = random; i < 5; {
    let (state, next) = @rng.draw(random)
    queue.push(next)
    continue i + 1, state
  } nobreak {
    random
  }
  {
    board: @rules.empty_board(),
    piece,
    rotation: 0,
    x: 3,
    y: 3,
    queue,
    seed,
    random,
    score: 0,
    lines: 0,
    mode: 0,
    fall: 0,
    grounded: 0,
    resets: 0,
    left: false,
    right: false,
    down: false,
    direction: 0,
    repeat_time: 0,
    repeated: false,
    edges: [],
  }
}

///|
pub fn clear_inputs(g : Game) -> Unit {
  g.left = false
  g.right = false
  g.down = false
  g.direction = 0
  g.repeat_time = 0
  g.repeated = false
  g.edges.clear()
}

///|
pub fn input(g : Game, action : Int32, pressed : Int32) -> Int32 {
  if action < 0 || action > 8 || (pressed != 0 && pressed != 1) {
    return -1
  }
  if action >= 6 {
    if pressed == 1 && g.mode != 2 {
      g.mode = if action == 6 {
        if g.mode == 0 {
          1
        } else {
          0
        }
      } else if action == 7 {
        1
      } else {
        0
      }
      clear_inputs(g)
    }
    return 0
  }
  if g.mode != 0 {
    return 0
  }
  if g.edges.length() >= 256 {
    return -1
  }
  g.edges.push((action, pressed == 1))
  0
}

///|
pub fn fits(g : Game, rotation : Int32, x : Int32, y : Int32) -> Bool {
  let points = cells(g.piece, rotation, x, y)
  for p in points {
    if p.x < 0 ||
      p.x >= 10 ||
      p.y < 0 ||
      p.y >= 24 ||
      @rules.cell(g.board, p.x, p.y) != 0 {
      return false
    }
  }
  true
}

///|
pub fn landing(g : Game) -> Int32 {
  for y = g.y; fits(g, g.rotation, g.x, y + 1); {
    continue y + 1
  } nobreak {
    y
  }
}

///|
fn grounded_reset(g : Game, was_grounded : Bool) -> Unit {
  if was_grounded && g.resets < 15 {
    g.grounded = 0
    g.resets += 1
  }
}

///|
pub fn shift(g : Game, dx : Int32, dy : Int32) -> Bool {
  if !fits(g, g.rotation, g.x + dx, g.y + dy) {
    return false
  }
  let grounded = !fits(g, g.rotation, g.x, g.y + 1)
  g.x += dx
  g.y += dy
  if dx != 0 {
    grounded_reset(g, grounded)
  }
  true
}

///|
pub fn rotate(g : Game, direction : Int32) -> Bool {
  if g.piece == 1 {
    return false
  }
  let r = (g.rotation + direction + 4) % 4
  let grounded = !fits(g, g.rotation, g.x, g.y + 1)
  for kick in [(0, 0), (-1, 0), (1, 0), (-2, 0), (2, 0), (0, -1), (0, -2)] {
    let (dx, dy) = kick
    if fits(g, r, g.x + dx, g.y + dy) {
      g.rotation = r
      g.x += dx
      g.y += dy
      grounded_reset(g, grounded)
      return true
    }
  }
  false
}

///|
fn game_over(g : Game) -> Unit {
  g.mode = 2
  clear_inputs(g)
}

///|
pub fn lock(g : Game) -> Unit {
  guard @rules.settle(
      g.board,
      cells(g.piece, g.rotation, g.x, g.y),
      g.score,
      g.lines,
      color=g.piece + 1,
    )
    is Some(result) else {
    game_over(g)
    return
  }
  g.board = result.board
  g.score = result.score
  g.lines = result.lines
  g.fall = 0
  g.grounded = 0
  g.resets = 0
  for y in 0..<4 {
    for x in 0..<10 {
      if @rules.cell(g.board, x, y) != 0 {
        game_over(g)
        return
      }
    }
  }
  g.piece = g.queue[0]
  g.rotation = 0
  g.x = 3
  g.y = 3
  if !fits(g, 0, 3, 3) {
    game_over(g)
    return
  }
  for i in 0..<4 {
    g.queue[i] = g.queue[i + 1]
  }
  let (random, piece) = @rng.draw(g.random)
  g.random = random
  g.queue[4] = piece
}
