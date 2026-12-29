///|
pub(all) suberror ParseError {
  InvalidCore
  InvalidPrerelease
  InvalidBuildMetadata
}

///|
fn Decimal::parse(part : StringView) -> Decimal raise ParseError {
  guard part =~ re"^(?:0|[1-9][0-9]*)$" else { raise InvalidCore }
  Decimal(part)
}

///|
fn Identifier::parse(part : StringView) -> Identifier raise ParseError {
  lexmatch part {
    re"^0[0-9]+$" => raise InvalidPrerelease
    re"^[0-9]+$" => Numeric(Decimal(part))
    re"^[0-9A-Za-z\-]+$" => NonNumeric(part)
    _ => raise InvalidPrerelease
  }
}

///|
pub fn Version::parse(source : StringView) -> Version raise ParseError {
  let main = match source.split_once("+") {
    Some((main, build)) => {
      guard build =~ re"^[0-9A-Za-z\-]+(?:\.[0-9A-Za-z\-]+)*$" else {
        raise InvalidBuildMetadata
      }
      main
    }
    None => source
  }
  let (core, prerelease) : (StringView, ReadOnlyArray[Identifier]) = match
    main.split_once("-") {
    Some((core, pre)) =>
      (core, [ for part in pre.split(".") => Identifier::parse(part) ])
    None => (main, [])
  }
  guard core.split_once(".") is Some((major, rest)) else { raise InvalidCore }
  guard rest.split_once(".") is Some((minor, patch)) else { raise InvalidCore }
  let core = (
    Decimal::parse(major),
    Decimal::parse(minor),
    Decimal::parse(patch),
  )
  { source, core, prerelease, }
}
