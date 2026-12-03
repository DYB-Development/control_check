# frozen_string_literal: true

require "test_helper"
require "control_check/controls/secrets"

class TestSecrets < Minitest::Test
  PRIVATE_KEY = "-----BEGIN RSA PRIVATE KEY-----"

  def result(sources, config = {})
    ControlCheck::Controls::Secrets.new(config, sources).result
  end

  def test_raises_a_finding_naming_the_file_line_and_kind_of_a_private_key
    found = result({ "config/deploy.pem" => "# deploy key\n#{PRIVATE_KEY}\nMIIEow\n" })["findings"]

    expected = [{ "finding" => "holds a secret", "kind" => "private key", "file" => "config/deploy.pem", "line" => 2 }]
    assert_equal expected, found
  end

  def test_raises_a_finding_for_a_cloud_access_key
    found = result({ "config/storage.yml" => "amazon:\n  access_key_id: AKIA#{"Q" * 16}\n" })["findings"]

    expected = [{ "finding" => "holds a secret", "kind" => "AWS access key", "file" => "config/storage.yml",
                  "line" => 2 }]
    assert_equal expected, found
  end

  def test_raises_a_finding_for_a_github_token
    found = result({ "bin/release" => "export GITHUB_TOKEN=ghp_#{"a1" * 18}\n" })["findings"]

    assert_equal [{ "finding" => "holds a secret", "kind" => "GitHub token", "file" => "bin/release", "line" => 1 }],
                 found
  end

  def test_raises_a_finding_for_a_stripe_secret_key
    found = result({ "config/stripe.rb" => "Stripe.api_key = \"sk_test_#{"x9" * 12}\"\n" })["findings"]

    assert_equal [{ "finding" => "holds a secret", "kind" => "Stripe secret key", "file" => "config/stripe.rb",
                    "line" => 1 }], found
  end

  def test_raises_a_finding_for_a_slack_token
    found = result({ "config/slack.yml" => "token: xoxb-1234567890-#{"Ab" * 12}\n" })["findings"]

    assert_equal [{ "finding" => "holds a secret", "kind" => "Slack token", "file" => "config/slack.yml",
                    "line" => 1 }], found
  end

  def test_raises_a_finding_for_a_google_api_key
    found = result({ "app/views/maps/show.html.erb" => "<script src=\"maps.js?key=AIza#{"Sy" * 17}Q\">\n" })

    assert_equal [{ "finding" => "holds a secret", "kind" => "Google API key", "file" => "app/views/maps/show.html.erb",
                    "line" => 1 }], found["findings"]
  end

  def test_raises_a_finding_for_a_committed_rails_master_key
    found = result({ "config/master.key" => "#{"0f" * 16}\n" })["findings"]

    assert_equal [{ "finding" => "is a committed secrets file", "kind" => "Rails master key",
                    "file" => "config/master.key" }], found
  end

  def test_raises_a_finding_for_a_committed_rails_credentials_key
    found = result({ "config/credentials/production.key" => "#{"0f" * 16}\n" })["findings"]

    assert_equal [{ "finding" => "is a committed secrets file", "kind" => "Rails credentials key",
                    "file" => "config/credentials/production.key" }], found
  end

  def test_raises_a_finding_for_a_committed_environment_file
    found = result({ ".env.production" => "DATABASE_PASSWORD=hunter2\n" })["findings"]

    assert_equal [{ "finding" => "is a committed secrets file", "kind" => "environment file",
                    "file" => ".env.production" }], found
  end

  def test_passes_an_example_environment_file
    assert result({ ".env.example" => "DATABASE_PASSWORD=\n", ".env.sample" => "", ".env.template" => "" })["passed"]
  end

  def test_passes_encrypted_rails_credentials_files
    ciphertext = "AKIA#{"Q" * 16}--#{"ab" * 8}\n"

    assert result({ "config/credentials.yml.enc" => ciphertext,
                    "config/credentials/production.yml.enc" => ciphertext })["passed"]
  end

  def test_counts_each_file_it_scanned_leaving_out_encrypted_credentials
    sources = { "config/credentials.yml.enc" => "", "config/storage.yml" => "", "README.md" => "" }

    assert_equal 2, result(sources)["items_checked"]
  end

  def test_passes_a_line_the_control_file_names_as_a_sample_value
    fixture = "stripe:\n  secret_key: sk_test_#{"x9" * 12}\n  other_key: sk_test_#{"y8" * 12}\n"
    config = { "sample_values" => [{ "file" => "test/fixtures/stripe.yml", "line" => 2 }] }

    expected = [{ "finding" => "holds a secret", "kind" => "Stripe secret key", "file" => "test/fixtures/stripe.yml",
                  "line" => 3 }]
    assert_equal expected, result({ "test/fixtures/stripe.yml" => fixture }, config)["findings"]
  end

  def test_reads_a_file_holding_bytes_that_are_not_utf8
    found = result({ "vendor/blob.dat" => "\xFF\xFE\n#{PRIVATE_KEY}\n" })["findings"]

    assert_equal [{ "finding" => "holds a secret", "kind" => "private key", "file" => "vendor/blob.dat", "line" => 2 }],
                 found
  end

  def test_a_finding_holds_no_part_of_the_secret_value
    secret = "ghp_Zq7#{"Wm4" * 12}"
    found = result({ "bin/release" => "GITHUB_TOKEN=#{secret}\n" })["findings"]

    refute_includes found.to_s, secret[4, 6]
  end

  def test_stops_the_run_naming_a_sample_value_file_that_is_not_committed
    config = { "sample_values" => [{ "file" => "test/fixtures/stripe.yml", "line" => 2 }] }
    error = assert_raises(ControlCheck::Error) { result({ "config/storage.yml" => "local: {}\n" }, config) }

    assert_includes error.message, "file test/fixtures/stripe.yml"
  end
end
