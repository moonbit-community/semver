# semver

Strict [SemVer 2.0.0](https://semver.org/spec/v2.0.0.html) parsing and comparison for MoonBit.

## Installation

```sh
moon add moonbit-community/semver
```

Import the package in `moon.pkg`:

```moonbit
import {
  "moonbit-community/semver",
}
```

## Usage

```moonbit
test {
  let rc = @semver.Version::parse("1.4.0-rc.2")
  let release = @semver.Version::parse("1.4.0")
  let build = @semver.Version::parse("1.4.0+linux.amd64")

  assert_true(rc < release)
  assert_true(release == build)
  assert_eq(build.to_string(), "1.4.0+linux.amd64")
}
```

Equality and ordering follow SemVer precedence. Both ignore build metadata;
`to_string()` preserves it. To distinguish builds, compare the full strings.

`Version::parse` raises `ParseError` on invalid input. It rejects `v1.2.3`,
`1.2`, and versions with surrounding whitespace.

Numeric identifiers have no fixed digit limit. Leading zeros are allowed in build
metadata (`1.2.3+01`) but not in version numbers (`1.02.3`) or numeric
pre-release identifiers (`1.2.3-01`).
