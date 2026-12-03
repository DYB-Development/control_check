# Changelog

## [Unreleased]

## [0.3.0] - 2026-12-03

### Added
- The summary holds the SHA-256 of the control file the run read, so a published control file can be matched to the results it produced.
- The summary and report say how many committed files the run read.
- The summary and report say how many items each control checked, and a control that checked none shows zero.
- A control file can list, under a top-level `criteria` section, the published standard criteria each control supports, and the summary and report carry them.
- A criterion with no standard or no reference stops the run with a message naming the control.

## [0.2.0] - 2026-12-02

### Changed
- A control file that names a class, attribute, method, job or file that is not in the code stops the run with a message naming it, and the check exits with status 2.
- An encryption class with no definition in the code, and an attribute that its class does not encrypt and its table in `db/schema.rb` does not hold, stop the run.
- An access trail controller with no definition, an action its controller does not define, and a recording call that appears nowhere in the code stop the run.
- A sign-in method that is not defined, a support session method the code neither defines nor calls, and a sign-in file that is not committed stop the run.
- A deletion job that is not in the code, or in a locked gem the record names, stops the run.
- A sample value file that is not committed stops the run.
- A control file key the checker does not know, at any level, stops the run with a message naming the key.
- A Ruby file a control reads that does not parse, including `db/schema.rb`, stops the run with a message naming its path.

### Fixed
- The encryption control reads only Ruby files in the application folder, so views, stylesheets and JavaScript are never reported as models.
- A call on a constant path whose first part is not a constant, such as `record_class::AIMS.keys`, is skipped instead of stopping the check, in controllers, models and recurring commands.

### Added
- A `verify` command rebuilds the report on the commit a summary names and says whether its SHA-256 digest matches the summary's digest.
- A mismatch names each control whose result differs from the summary.
- The verify command refuses to run, and exits with status 2, when the checkout is not at the summary's commit or the checker's version differs from the summary's, naming the commit or the version to install.
- The README shows how to check a summary's signature with cosign before verifying it.
- The encryption control raises a finding for each column in `db/schema.rb` whose name contains token, secret, password, credential or key and that the control file names neither sensitive nor not sensitive.
- A `not_sensitive` section in `.control_check.yml` lists, under each table name, the columns that look sensitive and are not.
- A `support_session` section in `.control_check.yml` names the sign-in method, the support session method it must answer through, and the sign-in files.
- The support session control passes when the sign-in method is defined once and answers through the support session method.
- A definition of the sign-in method that does not answer through the support session method, and each further definition, are findings.
- A call that signs a person in or switches to another user outside the sign-in files is a finding naming the call, file and line.
- A locked gem for acting as another user, such as pretender, is a finding naming the gem.
- A route that mentions impersonating is a finding naming the route, file and line.
- The secrets control runs on every check and reads every file committed at `HEAD`.
- A line holding a value shaped like a private key, an AWS access key, a GitHub token, a Stripe secret or restricted key, a Slack token or a Google API key is a finding naming the kind, file and line.
- A committed Rails master key, Rails credentials key or environment file is a finding naming the kind and file.
- A secrets finding never holds any part of the secret's value.
- A `secrets` section in `.control_check.yml` lists `sample_values` by file and line, and those lines are not findings.
- Encrypted Rails credentials files and example environment files are not findings.
- An `access_trail` section in `.control_check.yml` names the call that records access and each controller action that opens a sensitive record.
- The access trail control passes an action that makes the recording call itself, through a method of its controller, or through a `before_action` that runs for it.
- A named action that makes no recording call is a finding naming the controller and the action.
- A `retention` section in `.control_check.yml` names each record kept for a limited period, its retention period and the job that deletes it, and the gem that defines the job when one does.
- The retention control passes a record whose job exists in the code and is scheduled in the production section of `config/recurring.yml`, as a job class or in a command that calls it.
- A record whose job is not scheduled is a finding naming the record and the job.
- The retention report says it checks that each deletion job exists and is scheduled, and not what the job deletes.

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
