///|
/// Entry point for the CLI or runnable program in this template.
/// Keep main focused; move logic into the library package.
/// Run with `moon run cmd/main` from the project root.
fn main {
  println("Moonfall — MoonBit Tetris")
  println("Build: moonx scripts/build_web.mbtx")
  println(
    "Serve: python3 -m http.server 8000 --bind 127.0.0.1 --directory dist",
  )
}
