# frozen_string_literal: true

require "test_helper"
require "control_check/controls/secrets"

class TestSecrets < Minitest::Test
  PRIVATE_KEY = "-----BEGIN #{"RSA PRIVATE"} KEY-----".freeze

  def result(sources, config = {})
    ControlCheck::Controls::Secrets.new(config, sources).result
  end

  def test_raises_a_finding_naming_the_file_line_and_kind_of_a_private_key
    found = result({ "config/deploy.pem" => "# deploy key\n#{PRIVATE_KEY}\nMIIEow\n" })["findings"]

    expected = [{ "finding" => "holds a secret", "kind" => "private key", "file" => "config/deploy.pem", "line" => 2 }]
    assert_equal expected, found
  end
end
