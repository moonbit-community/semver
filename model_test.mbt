///|
// The reference model starts from generated values, not parsed text. Numbers
// are actual integers and words are ordered by their ASCII codes.
#derive(Debug)
priv struct Sample {
  core : (BigInt, BigInt, BigInt)
  prerelease : Array[Identifier]
  build : Array[Identifier]
}

///|
#derive(Debug)
priv enum Identifier {
  Number(BigInt)
  Word(String)
}

///|
fn Identifier::render(self : Identifier) -> String {
  match self {
    Number(n) => n.to_string()
    Word(text) => text
  }
}

///|
fn Sample::core_text(self : Sample) -> String {
  let (major, minor, patch) = self.core
  "\{major}.\{minor}.\{patch}"
}

///|
fn Sample::render(self : Sample) -> String {
  fn suffix(separator : String, ids : Array[Identifier]) -> String {
    guard !ids.is_empty() else { return "" }
    separator + ids.map(Identifier::render).join(".")
  }

  self.core_text() + suffix("-", self.prerelease) + suffix("+", self.build)
}

///|
fn Sample::precedence(self : Sample, other : Sample) -> Int32 {
  let order = self.core.compare(other.core)
  guard order == 0 else { return order }

  let left = self.prerelease
  let right = other.prerelease
  if left.is_empty() && !right.is_empty() {
    return 1
  }
  if right.is_empty() && !left.is_empty() {
    return -1
  }

  for i in 0..<left.length().min(right.length()) {
    let order = left[i].precedence(right[i])
    if order != 0 {
      return order
    }
  }
  left.length().compare(right.length())
}

///|
fn Identifier::precedence(self : Identifier, other : Identifier) -> Int32 {
  match (self, other) {
    (Number(a), Number(b)) => a.compare(b)
    (Number(_), Word(_)) => -1
    (Word(_), Number(_)) => 1
    (Word(a), Word(b)) => {
      for i in 0..<a.length().min(b.length()) {
        if a[i] != b[i] {
          return a[i].compare(b[i])
        }
      }
      a.length().compare(b.length())
    }
  }
}
