# frozen_string_literal: true

require_relative "lib/control_check/version"

Gem::Specification.new do |spec|
  spec.name = "control_check"
  spec.version = ControlCheck::VERSION
  spec.authors = ["tylercschneider"]
  spec.email = ["tylercschneider@gmail.com"]
  spec.homepage = "https://github.com/DYB-Development/control_check"
  spec.summary = "Reports whether the controls a Rails codebase declares exist in its committed code."
  spec.description = "control_check reads a Rails codebase's committed source at one commit, " \
                     "checks each control its control file names, " \
                     "and writes a JSON report and a summary carrying the report's digest."
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2.0"

  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{exe,lib}/**/*", "LICENSE", "README.md"]
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "prism", ">= 1.0"
end
