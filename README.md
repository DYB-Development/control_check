# control_check

Reports whether the controls a Rails codebase declares exist in its committed code.

The checker shows that a control exists in code. It does not show compliance with
any standard, and a passing report is not a certification.

It reads the source committed at `HEAD` with the Prism parser and never boots the
app. Files are listed from the commit and read from it, so an ignored file, an
untracked file or an uncommitted edit changes nothing in the report.

## Usage

Commit a control file named `.control_check.yml` at the root of the codebase. It names
each attribute that is sensitive, under the class that declares it:

```yaml
encryption:
  User:
    - ssn
    - phone
  Billing::Invoice:
    - account_number
```

Run the check from the root of the codebase:

```sh
bundle exec control_check check
bundle exec control_check check --out tmp/control_check
```

It writes `control_check_report.json` and `control_check_summary.json` to the folder it
runs in, or to the folder `--out` names, and prints the summary.

### The encryption control

For each attribute the control file names, the report says whether it is encrypted
with Rails' `encrypts`. An `encrypts` in a module the class includes counts, including
one inside an `included do` block of a concern. Models are read from `app/` and from
each hub folder, `hubs/<name>/app/`.

Each attribute that is not encrypted is a finding naming the class, the attribute, and
the file and line where the class is defined.

### The report

The report names the commit, the checker version and the SHA-256 digest of the control
file, and holds each control's result. Its keys are sorted and it holds no time, so two
runs on one commit with one checker version write the same bytes.

### The summary

The summary names the commit, the checker version, each control as `passed` or
`failed`, and the SHA-256 digest of the report file.

### Exit status

- `0` when every control passed.
- `1` when any control has a finding.
- `2` when no `.control_check.yml` is committed at `HEAD`.
- `64` when the command is not `check`.

## Installation

```ruby
gem "control_check", group: :development, require: false
```

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
