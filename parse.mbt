///|
pub(all) suberror ParseError {
  InvalidCore
  InvalidPrerelease
  InvalidBuildMetadata
}

///|
pub fn Version::parse(source : StringView) -> Version raise ParseError {
  let version = match source.split_once("+") {
    None => source
    Some((version, build)) => {
      guard build =~ re"^[0-9A-Za-z\-]+(?:\.[0-9A-Za-z\-]+)*$" else {
        raise InvalidBuildMetadata
      }
      version
    }
  }

  let (core, prerelease) = match version.split_once("-") {
    Some((core, suffix)) => (core, parse_prerelease(suffix))
    None => (version, [])
  }
  { source, core: Core::parse(core), prerelease, }
}

///|
fn Core::parse(text : StringView) -> Core raise ParseError {
  guard text.split_once(".") is Some((major, rest)) else { raise InvalidCore }
  guard rest.split_once(".") is Some((minor, patch)) else { raise InvalidCore }
  {
    major: Decimal::parse(major),
    minor: Decimal::parse(minor),
    patch: Decimal::parse(patch),
  }
}

///|
fn Decimal::parse(text : StringView) -> Decimal raise ParseError {
  guard text =~ re"^(?:0|[1-9][0-9]*)$" else { raise InvalidCore }
  Decimal(text)
}

///|
fn parse_prerelease(
  text : StringView,
) -> ReadOnlyArray[Identifier] raise ParseError {
  [
    for part in text.split(".") => Identifier::parse(part)
  ]
}

///|
fn Identifier::parse(text : StringView) -> Identifier raise ParseError {
  lexmatch text {
    re"^0[0-9]+$" => raise InvalidPrerelease
    re"^[0-9]+$" => Numeric(Decimal(text))
    re"^[0-9A-Za-z\-]+$" => NonNumeric(text)
    _ => raise InvalidPrerelease
  }
}
