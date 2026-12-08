///|
let game : Ref[@engine.Game?] = Ref(None)

///|
#export_name("game_reset")
pub fn game_reset(seed : UInt32) -> Int32 {
  game.val = Some(@engine.create(seed))
  0
}

///|
#export_name("game_input")
pub fn game_input(action : Int32, pressed : Int32) -> Int32 {
  match game.val {
    Some(g) => @engine.input(g, action, pressed)
    None => -1
  }
}

///|
#export_name("game_step")
pub fn game_step() -> Int32 {
  match game.val {
    Some(g) => {
      @engine.step(g)
      0
    }
    None => -1
  }
}

///|
#export_name("game_cell")
pub fn game_cell(x : Int32, y : Int32) -> Int32 {
  match game.val {
    Some(g) => @rules.cell(g.board, x, y)
    None => -1
  }
}

///|
#export_name("game_active_x")
pub fn game_active_x(i : Int32) -> Int32 {
  guard i >= 0 && i < 4 else { return -1 }
  match game.val {
    Some(g) => @engine.offset(g.piece, g.rotation, i).x + g.x
    None => -1
  }
}

///|
#export_name("game_active_y")
pub fn game_active_y(i : Int32) -> Int32 {
  guard i >= 0 && i < 4 else { return -1 }
  match game.val {
    Some(g) => @engine.offset(g.piece, g.rotation, i).y + g.y
    None => -1
  }
}

///|
#export_name("game_ghost_y")
pub fn game_ghost_y(i : Int32) -> Int32 {
  guard i >= 0 && i < 4 else { return -1 }
  match game.val {
    Some(g) => @engine.offset(g.piece, g.rotation, i).y + @engine.landing(g)
    None => -1
  }
}

///|
#export_name("game_next")
pub fn game_next(i : Int32) -> Int32 {
  guard i >= 0 && i < 5 else { return -1 }
  match game.val {
    Some(g) => g.queue[i]
    None => -1
  }
}

///|
#export_name("game_piece")
pub fn game_piece() -> Int32 {
  match game.val {
    Some(g) => g.piece
    None => -1
  }
}

///|
#export_name("game_score")
pub fn game_score() -> Int32 {
  match game.val {
    Some(g) => g.score
    None => 0
  }
}

///|
#export_name("game_lines")
pub fn game_lines() -> Int32 {
  match game.val {
    Some(g) => g.lines
    None => 0
  }
}

///|
#export_name("game_level")
pub fn game_level() -> Int32 {
  match game.val {
    Some(g) => @rules.level(g.lines)
    None => 1
  }
}

///|
#export_name("game_gravity")
pub fn game_gravity() -> Int32 {
  match game.val {
    Some(g) => @rules.gravity(@rules.level(g.lines))
    None => 1000
  }
}

///|
#export_name("game_mode")
pub fn game_mode() -> Int32 {
  match game.val {
    Some(g) => g.mode
    None => 3
  }
}

///|
#export_name("game_seed")
pub fn game_seed() -> UInt32 {
  match game.val {
    Some(g) => g.seed
    None => 0
  }
}

///|
#export_name("game_rng")
pub fn game_rng() -> UInt32 {
  match game.val {
    Some(g) => g.random
    None => 0
  }
}
