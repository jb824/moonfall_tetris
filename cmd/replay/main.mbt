///|
fn cost(board : @rules.Board, cleared : Int32) -> Int32 {
  let heights = Array::make(10, 0)
  let mut holes = 0
  let mut height = 0
  for x in 0..<10 {
    let mut occupied = false
    for y in 0..<24 {
      if @rules.cell(board, x, y) != 0 {
        if !occupied {
          heights[x] = 24 - y
          occupied = true
        }
      } else if occupied {
        holes += 1
      }
    }
    height += heights[x]
  }
  let mut bumpiness = 0
  for x in 0..<9 {
    bumpiness += (heights[x] - heights[x + 1]).abs()
  }
  height * 51 + holes * 850 + bumpiness * 35 - cleared * 800
}

///|
fn main {
  let g = @engine.create(1)
  let moves : Array[Json] = []
  for turn = 0; turn < 400 && g.lines < 12 && g.mode == 0; turn = turn + 1 {
    let mut best = 2147483647
    let mut chosen = (0, 3)
    for rotation in 0..<4 {
      for x in -3..<10 {
        if !@engine.fits(g, rotation, x, 3) {
          continue
        }
        let y = for y = 3; @engine.fits(g, rotation, x, y + 1); {
          continue y + 1
        } nobreak {
          y
        }
        let points = @engine.cells(g.piece, rotation, x, y)
        match @rules.settle(g.board, points, g.score, g.lines) {
          Some(result) => {
            let c = cost(result.board, result.cleared)
            if c < best {
              best = c
              chosen = (rotation, x)
            }
          }
          None => ()
        }
      }
    }
    let (rotation, x) = chosen
    for _ in 0..<rotation {
      ignore(@engine.input(g, 3, 1))
      @engine.step(g)
    }
    let dx = x - g.x
    let action = if dx < 0 { 0 } else { 1 }
    for _ in 0..<dx.abs() {
      ignore(@engine.input(g, action, 1))
      ignore(@engine.input(g, action, 0))
      @engine.step(g)
    }
    ignore(@engine.input(g, 5, 1))
    @engine.step(g)
    let entry : Json = { "rotations": rotation, "x": x }
    moves.push(entry)
    println(
      "piece \{turn}: rotation \{rotation}, dx \{dx}, lines \{g.lines}, score \{g.score}",
    )
  }
  let board : Array[Json] = []
  for y in 0..<24 {
    let row : Array[Json] = []
    for x in 0..<10 {
      row.push(Json::number(@rules.cell(g.board, x, y).to_double()))
    }
    board.push(Json::array(row))
  }
  let fixture : Json = {
    "seed": 1,
    "ruleset": "moonbit-tetris-v1",
    "protocol": "For each move, press CW and step once per rotation; press+release direction and step once per horizontal cell until origin x; press hard drop then step once. All ordinary gameplay edges; no state injection.",
    "moves": moves,
    "expected": {
      "lines": g.lines,
      "score": g.score,
      "level": @rules.level(g.lines),
      "piece": g.piece,
      "random": g.random.to_double(),
      "queue": g.queue,
      "board": board,
      "mode": g.mode,
      "x": g.x,
      "y": g.y,
      "rotation": g.rotation,
      "fall": g.fall,
      "grounded": g.grounded,
      "resets": g.resets,
    },
  }
  @fs.mkdir("fixtures", allow_existing=true)
  @fs.write_text("fixtures/replay.json", fixture.stringify(indent=2))
  println(
    "Saved \{moves.length()} placements; lines \{g.lines}, score \{g.score}, mode \{g.mode}",
  )
}
