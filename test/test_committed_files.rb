# frozen_string_literal: true

require "test_helper"
require "control_check/committed_files"

class TestCommittedFiles < Minitest::Test
  include GitRepo

  def test_lists_committed_files_and_leaves_out_uncommitted_ones
    dir = build_repo("app/models/user.rb" => "class User; end\n")
    write_files(dir, "app/models/draft.rb" => "class Draft; end\n")

    assert_equal ["app/models/user.rb"], ControlCheck::CommittedFiles.new(dir).paths
  end
end
