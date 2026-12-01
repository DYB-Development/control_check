# frozen_string_literal: true

require "test_helper"
require "control_check/lockfile"

class TestLockfile < Minitest::Test
  LOCKFILE = <<~LOCK
    GIT
      remote: https://github.com/example/access_trail.git
      revision: abc123
      specs:
        access_trail (0.4.0)
          rails (>= 7.1)

    GEM
      remote: https://rubygems.org/
      specs:
        pretender (0.5.0)
          actionpack (>= 6.1)
        rails (8.0.1)

    PLATFORMS
      ruby

    DEPENDENCIES
      pretender
  LOCK

  def test_lists_the_name_of_each_locked_gem
    assert_equal %w[access_trail pretender rails], ControlCheck::Lockfile.new(LOCKFILE).gems
  end
end
