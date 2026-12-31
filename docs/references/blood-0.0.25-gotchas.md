# Blood `0.0.25` Language & Stdlib Gotchas

## Syntax & Bindings
- Write `let x = ...` (never `let mut`). Mutability is controlled at parameter/borrow sites (`mut x`).
- Never name a parameter `self` (reserved keyword); use `s`, `tc`, `tr`, `m`, `hw`, etc.
- Single-line `match` arms require a comma: `match x { .Some(v) => a, .None => b }`.
- String concatenation does not support `str + str`; use string interpolation (`"$a$b"`) or triple-quoted multiline literals (`"""..."""`).

## Error Handling & Option Binding
- Do not write `if try expr is .Ok(v)`; bind `let res = try expr` first, then `if res is .Ok(v)`.
- For 2-error stdlib calls (`parse_u64`, `parse_i64`, `read_text`, `Process.run`), bind with an explicit `Option` type:
  ```blood
  let out: Option<std.sys.Output> = try std.sys.Process.run(cmd)
  ```
- Use `std.f64.pow` (not `std.math.pow`) and `for ... else` (not manual flag + `break` loops).

## Ownership, Views & Borrowing
- `std.sys.Process.run(cmd)` and `std.text.from_utf8(bytes)` borrow their argument — do not pass `move`.
- `for item in vec` borrows `item`; call `item.clone()` only when storing it in an owned collection.
- Avoid aliasing a `mut` borrow with a field read from the same struct in one call: bind `let owner = s.overlay_state.trigger` before calling `open_overlay(mut s, ...)`.
- Do not store capturing closures in local `let` bindings — use a `priv fn` helper instead.
- Generic enum extraction returning a payload (`fn reading_value<T>(move r: Reading<T>) -> Option<T>`) requires `move r` so borrowed views do not fail `view_escapes`.
- When returning an owned `str` derived from a borrowed `str` slice, construct from static literals or `.clone()` cleanly without returning a view tied to the input parameter.
- For `Map.new()` inside a branch whose type is not yet constrained, annotate the `let` binding type explicitly (e.g. `let (a, b): (Map<str, u64>, Map<str, u64>) = ...`).

## FFI & Lint Rules
- Bare `str` cannot cross C `extern service` boundaries; use `std.ffi.CStr` (`c"..."` static literals, or `std.ffi.CStr.from_str(s)` inside `provide { std.mem.Arena }`).
- Declare imported C symbols in `package.blood` under `ffi: Ffi { symbols: [...] }`.
- Never leave unreachable `pub` functions (`blood lint[unwired_export]`).
- `std.sys.Fs` exposes `lstat` (not `stat`); on POSIX, `lstat` resolves intermediate symlinks in the path and stats the target file itself.
