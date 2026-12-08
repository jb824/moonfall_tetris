// Learn more about moon.mod configuration:
// https://docs.moonbitlang.com/en/latest/toolchain/moon/module.html
//
// To add a dependency, run this command in your terminal:
//   moon add moonbitlang/x
//
// Or manually declare it in `import`, for example:
// import {
//   "moonbitlang/x@0.4.6",
// }

name = "username/tetris"

version = "0.1.0"

readme = "README.mbt.md"

repository = "https://github.com/jb824/moonfall_tetris"

license = "Apache-2.0"

keywords = [ "tetris", "wasm", "verification" ]

preferred_target = "wasm"

description = "A deterministic MoonBit falling-block game with verified settlement rules and a browser WASM host"
