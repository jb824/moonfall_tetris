///|
pub fn offset(piece : Int32, rotation : Int32, index : Int32) -> @rules.Cell {
  let coords = match piece {
    0 => [(0, 1), (1, 1), (2, 1), (3, 1)]
    1 => [(1, 0), (2, 0), (1, 1), (2, 1)]
    2 => [(1, 0), (0, 1), (1, 1), (2, 1)]
    3 => [(1, 0), (2, 0), (0, 1), (1, 1)]
    4 => [(0, 0), (1, 0), (1, 1), (2, 1)]
    5 => [(0, 0), (0, 1), (1, 1), (2, 1)]
    _ => [(2, 0), (0, 1), (1, 1), (2, 1)]
  }
  let (a, b) = coords[index]
  let size = if piece == 0 { 3 } else { 2 }
  for r = 0, x = a, y = b; r < (if piece == 1 { 0 } else { rotation }); {
    continue r + 1, size - y, x
  } nobreak {
    { x, y, }
  }
}

///|
pub fn cells(
  piece : Int32,
  rotation : Int32,
  x : Int32,
  y : Int32,
) -> Array[@rules.Cell] {
  Array::makei(4, i => {
    let p = offset(piece, rotation, i)
    { x: x + p.x, y: y + p.y, }
  })
}
