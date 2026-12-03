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

To check that support staff act as another user only inside a recorded support session,
add a `support_session` section naming the method that answers who is signed in, the
support session method it must answer through, and the files that make up the normal
sign-in flow:

```yaml
support_session:
  sign_in_method: current_user
  support_session_method: effective_person
  sign_in_files:
    - app/controllers/support_sign_ins_controller.rb
    - app/controllers/users/sessions_controller.rb
```

To check that each action opening a sensitive record writes an access trail entry, add an
`access_trail` section naming the call that records access, as it is written in the code,
and each such action under its controller:

```yaml
access_trail:
  recording_call: Integrations::Hub.record_access
  actions:
    Integrations::CallsController:
      - show
```

To check that each record kept for a limited period has a scheduled job that deletes it,
add a `retention` section naming each record, its retention period and the job that
deletes it. The job is a job class, or a receiver and method as a recurring command calls
it. A job that a gem defines names that gem under `gem`:

```yaml
retention:
  Integrations::Call:
    period: 90 days
    job: Integrations::DeleteOldCallsJob
  AccessTrail::Entry:
    period: 1 year
    job: AccessTrail.prune
    gem: access_trail
```

To say that a column whose name looks sensitive is not, add a `not_sensitive` section
naming it under its table, as `db/schema.rb` names the table:

```yaml
not_sensitive:
  users:
    - reset_password_sent_at
  deploy_steps_step_runs:
    - key
```

To let a line holding a test or sample value pass the secrets control, add a `secrets`
section naming the file and line of each one:

```yaml
secrets:
  sample_values:
    - file: test/fixtures/stripe.yml
      line: 2
```

To name the criteria from published standards that a control supports, add a `criteria`
section listing, under each control's name, a `standard` and a `reference` for each
criterion. The controls it may name are `encryption`, `secrets`, `support_session`,
`access_trail` and `retention`. The list only records which requirement each control
relates to, and the checker does not judge whether the repo meets it:

```yaml
criteria:
  encryption:
    - standard: SOC 2
      reference: CC6.1
    - standard: PCI DSS
      reference: "3.5"
  retention:
    - standard: GDPR
      reference: Article 5(1)(e)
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

The control also reads the committed `db/schema.rb`. Each column whose name contains
`token`, `secret`, `password`, `credential` or `key`, and that the control file names neither
as a sensitive attribute nor under `not_sensitive`, is a finding naming the table, the column,
and the file and line where the column is declared. A class's table is the one its model sets
with `self.table_name`, or else the plural of its full name, such as `billing_invoices` for
`Billing::Invoice`, or of its own name, such as `invoices`, whichever the schema holds.

### The support session control

The control runs only when the control file has a `support_session` section. It reads
the committed Ruby files under `app/`, `hubs/`, `lib/` and `config/`, the committed
`Gemfile.lock`, and the committed `config/routes.rb` and files under `config/routes/`.

It passes when the sign-in method is defined once and its body calls the support session
method. Each of these is a finding:

- Its first definition does not call the support session method, naming the file and line.
- Each later definition of it, naming the file and line.
- A call to `sign_in`, `bypass_sign_in`, `start_support_session` or `impersonate_user` in a
  file that is not a sign-in file, naming the call, the file and the line.
- A locked `pretender`, `devise_masquerade` or `switch_user` gem, naming the gem.
- A route whose line mentions impersonating or masquerading, naming the route, the file and
  the line.

### The access trail control

The control runs only when the control file has an `access_trail` section. It reads the
committed Ruby files under `app/`, `hubs/`, `lib/` and `config/`.

For each action the control file names, the report says whether it records access. An
action records access when its own body makes the recording call, when a method of the same
controller that it calls makes it, or when a `before_action` in the controller that runs for
the action makes it, following the callback's `only` and `except`. The recording call is
matched by its receiver and method name exactly as the control file writes them. A named
action that makes no recording call is a finding naming the controller and the action.

### The retention control

The control runs only when the control file has a `retention` section. It reads the
committed `config/recurring.yml`, the committed Ruby files under `app/`, `hubs/`, `lib/` and
`config/`, and the committed `Gemfile.lock`.

It checks that each record's deletion job exists in the code and is scheduled, and not what
the job deletes. The report lists each record with its period and job, and says this under
`checks`.

A job is scheduled when a task in the `production` section of `config/recurring.yml` names
it as its `class`, or when the task's `command` calls it. A command calls a job class when it
calls any method on that class, such as `perform_later`, and calls `AccessTrail.prune` when it
makes that call. A job exists when the code defines a class or module with its full name, or
defines its method on self or in `class << self`, or when the record names a `gem` that is
locked in `Gemfile.lock`. A record whose job is not scheduled is a finding naming the record
and the job.

### The secrets control

The control runs on every check. It reads every file committed at `HEAD` and passes when
none of them holds a secret. Each of these is a finding:

- A line holding a value shaped like a private key, an AWS access key, a GitHub token, a
  Stripe secret or restricted key, a Slack token or a Google API key, naming the kind of
  secret, the file and the line.
- A committed `config/master.key`, a key under `config/credentials/`, or an environment
  file such as `.env` or `.env.production`, naming the kind of file and the file.

A finding never holds any part of the secret's value. A line the control file names under
`sample_values` is not a finding. Encrypted credentials files, `config/credentials.yml.enc`
and the `.yml.enc` files under `config/credentials/`, are not read, and an environment file
ending in `.example`, `.sample` or `.template` is not a finding. Secrets in commits before
`HEAD` are not checked.

### What stops the run

The check stops, writes no report, prints a message and exits with status 2 when:

- The control file names something that is not in the code: an encryption class with no
  definition, an attribute its class does not encrypt and its table does not hold, a
  `not_sensitive` column its table does not hold, an access trail controller with no
  definition or an action it does not define, a recording call that appears nowhere, a
  sign-in method that is not defined, a support session method the code neither defines nor
  calls, a deletion job that does not exist, or a sign-in file or sample value file that is
  not committed. The message names it.
- The control file holds a key the checker does not know, at any level. The message names
  the key.
- A criterion under `criteria` has no `standard` or no `reference`, or is not written as
  the two. The message names the control.
- A Ruby file a control reads, or `db/schema.rb`, does not parse. The message names its path.

### The report

The report names the commit, the checker version, the SHA-256 digest of the control
file and the number of committed files the run read, and holds each control's result. Its
keys are sorted and it holds no time, so two runs on one commit with one checker version
write the same bytes.

Each control's result names under `items_checked` how many items the control checked, and
says `0` when it checked none:

- Encryption: each attribute the control file names.
- Support session: each committed Ruby file it searched under `app/`, `hubs/`, `lib/` and
  `config/`.
- Access trail: each action the control file names.
- Retention: each record the control file names.
- Secrets: each committed file it scanned, leaving out encrypted credentials files.

The report's `criteria` names, under each control the run checked, the criteria the
control file lists for it, and an empty list for a control it lists none for.

### The summary

The summary names the commit, the checker version, the SHA-256 digest of the control
file as committed at that commit, each control as `passed` or `failed`, the standard
criteria each control supports under `criteria`, the number of committed files the run read
under `files_read`, how many items each control checked under `items_checked`, and the
SHA-256 digest of the report file. A repo that publishes its control file lets a reader confirm
it is the file the results came from.

### Exit status

- `0` when every control passed.
- `1` when any control has a finding.
- `2` when no `.control_check.yml` is committed at `HEAD`, or when the run stops for one of
  the reasons above.
- `64` when the command is neither `check` nor `verify`.

## Verifying a published summary

A summary is signed in CI with cosign, using the CI run's GitHub identity, and the signature
is recorded in Sigstore's public log. An auditor with read access to the codebase checks the
signature first, then has the checker rebuild the report on the commit the summary names.

### 1. Check the signature with cosign

The verify command does not check the signature. Check it with
[cosign](https://docs.sigstore.dev/cosign/system_config/installation/), passing the bundle CI
published beside the summary and the workflow that signed it:

```sh
cosign verify-blob control_check_summary.json \
  --bundle control_check_summary.json.sigstore.json \
  --certificate-identity "https://github.com/OWNER/REPO/.github/workflows/WORKFLOW.yml@refs/heads/main" \
  --certificate-oidc-issuer "https://token.actions.githubusercontent.com"
```

Replace `OWNER/REPO` with the repository, `WORKFLOW.yml` with the workflow file that signs the
summary, and `refs/heads/main` with the branch it ran on. Cosign prints `Verified OK` when the
signature is valid, was made by that workflow, and is in the public log. Go on to the next step
only when it does.

### 2. Rebuild the report and compare

Check out the commit the summary names, install the checker version it names, and run verify
from the root of the codebase:

```sh
git checkout <commit>
bundle exec control_check verify control_check_summary.json
```

The command rebuilds the report from the committed code and compares the SHA-256 digest of the
rebuilt report with the digest the summary names. It prints whether the two match. When they do
not, it also names each control whose result differs from the summary.

It refuses to run, prints a message and exits with status 2 when:

- The checkout is not at the commit the summary names. The message names that commit.
- The checker's version differs from the version the summary names. The message names the
  version to install.
- No summary file is at the path given.
- The rebuilt report stops for one of the reasons the check command stops.

### Verify exit status

- `0` when the digests match.
- `1` when they do not match.
- `2` when the command refuses to run.
- `64` when no summary file is given.

## Installation

```ruby
gem "control_check", group: :development, require: false
```

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
