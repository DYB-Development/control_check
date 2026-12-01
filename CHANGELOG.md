# Changelog

## [Unreleased]

## [0.1.0] - 2026-12-01

### Added
- `control_check check` reads the committed `.control_check.yml` and reports, for each attribute it names sensitive, whether that attribute is encrypted.
- An attribute encrypted in a module its class includes is reported as encrypted.
- Each attribute left unencrypted is a finding naming the class, the attribute, and the file and line where the class is defined.
- Models are read from the app folder and from each hub folder.
- Files are listed and read from the commit, so an ignored or uncommitted file changes nothing.
- The report names the commit, the checker version and the control file's digest, sorts its keys and holds no time.
- The summary names the commit, the checker version, each control as passed or failed, and the report's SHA-256 digest.
- The command exits non-zero when any control has a finding.
