///|
/// Equality and ordering ignore build metadata. `to_string()` preserves it.
struct Version {
  source : StringView
  core : Core
  prerelease : ReadOnlyArray[Identifier]
}

///|
#derive(Eq, Compare)
priv struct Core {
  major : Decimal
  minor : Decimal
  patch : Decimal
}

///|
// Without leading zeros, StringView's length-first order is numeric order.
#derive(Eq, Compare)
priv struct Decimal(StringView)

///|
#derive(Eq)
priv enum Identifier {
  Numeric(Decimal)
  NonNumeric(StringView)
}

///|
impl Compare for Identifier with fn compare(self, other) {
  match (self, other) {
    (Numeric(a), Numeric(b)) => Compare::compare(a, b)
    (Numeric(_), NonNumeric(_)) => -1
    (NonNumeric(_), Numeric(_)) => 1
    (NonNumeric(a), NonNumeric(b)) => a.lexical_compare(b)
  }
}

///|
pub impl Compare for Version with fn compare(self, other) {
  let order = Compare::compare(self.core, other.core)
  guard order == 0 else { return order }

  match (self.prerelease, other.prerelease) {
    ([], []) => 0
    ([], _) => 1
    (_, []) => -1
    (a, b) => a.lexical_compare(b)
  }
}

///|
pub extend Version with Compare::{compare}

///|
pub impl Eq for Version with fn equal(self, other) {
  self.compare(other) == 0
}

///|
pub impl Show for Version with fn to_string(self) {
  self.source.to_owned()
}

///|
pub extend Version with Show::{to_string}
