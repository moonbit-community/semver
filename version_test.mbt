///|
using @semver {type Version}

///|
test "SemVer 2.0.0 section 11" {
  let examples = [
    "1.0.0-alpha", "1.0.0-alpha.1", "1.0.0-alpha.beta", "1.0.0-beta", "1.0.0-beta.2",
    "1.0.0-beta.11", "1.0.0-rc.1", "1.0.0", "2.0.0", "2.1.0", "2.1.1",
  ]
  let versions = examples.map(text => Version::parse(text))
  for i in 1..<versions.length() {
    assert_true(versions[i - 1] < versions[i])
  }
}

///|
fn assert_order(
  left : Version,
  right : Version,
  expected~ : Int32,
) -> Unit raise {
  let sign = expected.compare(0)
  let forward = left.compare(right).compare(0)
  let reverse = right.compare(left).compare(0)
  guard forward == sign else {
    fail("compare(\{left}, \{right}): expected \{sign}, got \{forward}")
  }
  guard reverse == -sign else {
    fail("compare(\{right}, \{left}): expected \{-sign}, got \{reverse}")
  }

  assert_eq(left == right, sign == 0)
  assert_eq(left < right, sign < 0)
  assert_eq(left > right, sign > 0)
}

///|
test "QuickCheck: ordering agrees with the model and is transitive" {
  @qc.check(
    (input : (Sample, Sample, Sample, Byte, Byte)) => {
      let (a, second, third, depth_b, depth_c) = input
      let b = a.related(second, depth_b)
      let c = a.related(third, depth_c)

      let x = Version::parse(a.render())
      let y = Version::parse(b.render())
      let z = Version::parse(c.render())
      assert_order(x, y, expected=a.precedence(b))
      assert_order(y, z, expected=b.precedence(c))
      assert_order(x, z, expected=a.precedence(c))

      if x <= y && y <= z {
        assert_true(x <= z)
      }
      x == x && x.compare(x) == 0
    },
    count=3000,
    max_size=12,
    seed=5,
  )
}

///|
test "QuickCheck: comparison ignores build metadata, formatting preserves it" {
  @qc.check(
    (input : (Sample, Sample)) => {
      let (sample, other) = input
      let (major, minor, patch) = sample.core
      let base = { ..sample, build: [], }.render()
      let tagged = "\{base}+0\{major}.\{minor}-\{patch}.00\{patch}"

      let plain = Version::parse(base)
      let build = Version::parse(tagged)
      let reference = Version::parse(other.render())
      assert_order(plain, build, expected=0)
      assert_eq(plain.compare(reference), build.compare(reference))
      build.to_string() == tagged
    },
    count=1000,
    max_size=12,
    seed=6,
  )
}

///|
test "QuickCheck: common pre-release identifiers do not change the order" {
  @qc.check(
    (input : (Sample, Identifier, Identifier)) => {
      let (sample, first, second) = input
      let prefix = sample.prerelease
      let left = { ..sample, prerelease: prefix + [first, second], }
      let right = { ..sample, prerelease: prefix + [second, first], }

      let x = Version::parse(left.render())
      let y = Version::parse(right.render())
      assert_order(x, y, expected=first.precedence(second))
      true
    },
    count=1000,
    max_size=16,
    seed=8,
  )
}

///|
test "QuickCheck: words follow ASCII order, including prefixes and case" {
  @qc.check(
    (input : (Identifier, Byte)) => {
      let (id, index) = input
      let word = match id {
        Number(n) => "\{n}-"
        Word(text) => text
      }
      let i = index.to_int() % 26
      let letter = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"[i:i + 1]
      let base = "0.0.0-\{word}"

      let prefix = Version::parse(base)
      let upper = Version::parse("\{base}\{letter}")
      let lower = Version::parse("\{base}\{letter.to_lower()}")
      let longer = Version::parse("\{base}\{letter}0")
      prefix < upper && upper < lower && upper < longer && longer < lower
    },
    count=1000,
    max_size=100,
    seed=9,
  )
}

///|
test "QuickCheck: adjacent integers beyond machine precision stay distinct" {
  let positions = [("", ".0.0"), ("1.", ".0"), ("1.0.", ""), ("1.0.0-rc.", "")]
  @qc.check(
    (input : (Bytes, Byte)) => {
      let (bytes, width) = input
      let digits = (BigInt::from_octets(bytes) + 1N).to_string()
      let common = digits + "0".repeat(20 + width.to_int())

      for (prefix, suffix) in positions {
        let left = Version::parse("\{prefix}\{common}0\{suffix}")
        let right = Version::parse("\{prefix}\{common}1\{suffix}")
        assert_order(left, right, expected=-1)
      }
      true
    },
    count=300,
    seed=7,
  )
}
