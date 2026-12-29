///|
impl @qc.Arbitrary for Sample with fn arbitrary(size, state) {
  let (major, minor, patch) : (BigInt, BigInt, BigInt) = @qc.gen(size~, state~)

  // Array's default generator gives its first element size zero, so the
  // first word would always be a single character.
  fn identifiers() -> Array[Identifier] {
    let count = @qc.int_range(0, size, inclusive=true).run(size, state)
    @qc.spawn().array_with_size(count).run(size, state)
  }

  {
    core: (major.abs(), minor.abs(), patch.abs()),
    prerelease: identifiers(),
    build: identifiers(),
  }
}

///|
impl @qc.Arbitrary for Identifier with fn arbitrary(size, state) {
  if state.next_uint(limit=2) == 0 {
    let n : BigInt = @qc.gen(size~, state~)
    return Number(n.abs())
  }

  fn fragment(alphabet : String) -> String {
    let length = @qc.int_range(0, size, inclusive=true).run(size, state)
    let chars = @qc.elements(alphabet.to_array()).array_with_size(length)
    String::from_array(chars.run(size, state))
  }

  // A non-numeric identifier may begin with any number of zeros.
  let digits = "0123456789"
  let non_digits = "-ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
  let first_non_digit = @qc.elements(non_digits.to_array()).run(size, state)
  let prefix = fragment(digits)
  let suffix = fragment(non_digits + digits)
  Word("\{prefix}\{first_non_digit}\{suffix}")
}

///|
// Independent samples rarely agree even on the major version. Share a prefix
// to exercise each possible tie-breaker, including a difference in build only.
fn Sample::related(self : Sample, other : Sample, depth : Byte) -> Sample {
  let (major, minor, _) = self.core
  let (_, next_minor, next_patch) = other.core
  match depth.to_int() % 6 {
    0 => other
    1 => { ..other, core: (major, next_minor, next_patch), }
    2 => { ..other, core: (major, minor, next_patch), }
    3 => { ..other, core: self.core, }
    4 =>
      {
        ..other,
        core: self.core,
        prerelease: self.prerelease + other.prerelease,
      }
    _ => { ..self, build: other.build, }
  }
}

///|
// Trying n - 1 first can exhaust the shrink budget on a single large number.
fn smaller_numbers(n : BigInt) -> Iter[BigInt] {
  [|0N, 1N, n >> (n.bit_length() / 2)|].filter(x => x < n)
}

///|
impl @qc.Shrink for Identifier with fn shrink(self) {
  match self {
    Number(n) => smaller_numbers(n).map(x => Number(x))
    Word(text) =>
      @qc.Shrink::shrink(text)
      .filter(s => s =~ re"^[0-9]*[a-zA-Z\-][0-9a-zA-Z\-]*$")
      .map(s => Word(s))
  }
}

///|
impl @qc.Shrink for Sample with fn shrink(self) {
  let (major, minor, patch) = self.core
  let cores = smaller_numbers(major)
    .map(n => (n, minor, patch))
    .concat(smaller_numbers(minor).map(n => (major, n, patch)))
    .concat(smaller_numbers(patch).map(n => (major, minor, n)))

  let suffixes = @qc.Shrink::shrink((self.prerelease, self.build)).map(pair => {
    let (prerelease, build) = pair
    { ..self, prerelease, build, }
  })
  cores.map(core => { ..self, core, }).concat(suffixes)
}
