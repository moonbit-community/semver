///|
using @semver {type ParseError}

///|
// SemVer 2.0.0 FAQ grammar. Match the whole input independently of the
// parser's decisions about which separators to split on.
let grammar : @string.Regex = {
  let number = re"0|[1-9][0-9]*"
  let word = re"[0-9]*[A-Za-z\-][0-9A-Za-z\-]*"
  let core = number + re"\." + number + re"\." + number

  fn dotted(id : @string.Regex) -> @string.Regex {
    id + (re"\." + id).repeat()
  }

  let prerelease = re"-" + dotted(number | word)
  let build = re"\+" + dotted(re"[0-9A-Za-z\-]+")
  re"^" + core + prerelease.repeat(max=1) + build.repeat(max=1) + re"$"
}

///|
fn agrees_with_grammar(text : String) -> Bool {
  let valid = grammar.execute(text) is Some(_)
  try Version::parse(text) catch {
    _ => !valid
  } noraise {
    version => valid && version.to_string() == text
  }
}

///|
test "QuickCheck: valid versions round-trip from a substring" {
  @qc.check(
    (sample : Sample) => {
      let text = sample.render()
      let wrapped = "[\{text}]"
      let parsed = Version::parse(wrapped[1:1 + text.length()])

      assert_true(grammar.execute(text) is Some(_))
      assert_eq(parsed.to_string(), text)
      parsed == Version::parse(text)
    },
    count=1000,
    max_size=14,
    seed=1,
    counterexample_context=Sample::render,
  )
}

///|
fn single_edits(
  text : String,
  position : UInt32,
  token : String,
) -> Array[String] {
  let i = (position % text.length().reinterpret_as_uint()).reinterpret_as_int()
  let before = text[:i]
  let after = text[i + 1:]
  [
    "\{before}\{after}",
    "\{before}\{token}\{after}",
    "\{before}\{token}\{text[i:]}",
    "\{text}\{token}",
  ]
}

///|
test "QuickCheck: arbitrary text and single edits match the grammar" {
  @qc.check(agrees_with_grammar, count=2000, seed=2)
  @qc.check(
    (input : (Sample, UInt32, Char, Byte)) => {
      let (sample, position, ch, kind) = input
      let tokens = [".", "+", "-", "0", ch.to_string()]
      let token = tokens[kind.to_int() % tokens.length()]

      for edited in single_edits(sample.render(), position, token) {
        guard agrees_with_grammar(edited) else {
          fail("grammar mismatch: \{repr(edited)}")
        }
      }
      true
    },
    count=2500,
    max_size=12,
    seed=3,
  )
}

///|
fn parse_error(text : String) -> ParseError? {
  try Version::parse(text) catch {
    error => Some(error)
  } noraise {
    _ => None
  }
}

///|
fn check_invalid_core(sample : Sample) -> Unit raise {
  let (major, minor, patch) = sample.core
  let core = sample.core_text()
  let invalid = [
    "\{major}.\{minor}",
    "\{core}.\{major}",
    "\{major}..\{patch}",
    "0\{core}",
    "\{major}.0\{minor}.\{patch}",
    "\{major}.\{minor}.0\{patch}",
    "v\{core}",
    " \{core}",
    "\{core}\n",
  ]
  for text in invalid {
    guard parse_error(text) is Some(InvalidCore) else { fail(repr(text)) }
  }
}

///|
fn check_invalid_suffixes(sample : Sample) -> Unit raise {
  let (major, minor, _) = sample.core
  let core = sample.core_text()
  let ids = sample.prerelease.map(Identifier::render).join(".")
  let invalid = ["", ".\{ids}", "\{ids}.", "\{ids}..\{major}", "\{ids}_"]
  for suffix in invalid {
    let pre = "\{core}-\{suffix}"
    let build = "\{core}+\{suffix}"
    guard parse_error(pre) is Some(InvalidPrerelease) else { fail(pre) }
    guard parse_error(build) is Some(InvalidBuildMetadata) else { fail(build) }
  }

  let repeated_plus = "\{core}+\{major}+\{minor}"
  guard parse_error(repeated_plus) is Some(InvalidBuildMetadata) else {
    fail(repeated_plus)
  }
}

///|
test "QuickCheck: parse errors identify the malformed component" {
  @qc.check(
    (sample : Sample) => {
      check_invalid_core(sample)
      check_invalid_suffixes(sample)

      let base = { ..sample, build: [], }.render()
      let separator = if sample.prerelease.is_empty() { "-" } else { "." }
      let leading_zero = "\{base}\{separator}0\{sample.core.0}"
      parse_error(leading_zero) is Some(InvalidPrerelease) &&
      parse_error(leading_zero + "-") is None
    },
    count=300,
    max_size=10,
    seed=4,
  )
}
