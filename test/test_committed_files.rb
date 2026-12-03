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

  def test_reads_a_file_as_committed_ignoring_uncommitted_edits
    dir = build_repo("app/models/user.rb" => "class User; end\n")
    write_files(dir, "app/models/user.rb" => "class User; encrypts :ssn; end\n")

    assert_equal "class User; end\n", ControlCheck::CommittedFiles.new(dir).read("app/models/user.rb")
  end

  def test_names_the_commit_it_reads
    dir = build_repo("README.md" => "hello\n")

    assert_equal git(dir, "rev-parse", "HEAD").strip, ControlCheck::CommittedFiles.new(dir).commit
  end

  def test_reads_several_files_as_committed_in_one_call
    dir = build_repo("a.rb" => "one\n", "b/c.txt" => "two\nthree\n")
    write_files(dir, "a.rb" => "edited\n")

    assert_equal({ "a.rb" => "one\n", "b/c.txt" => "two\nthree\n" },
                 ControlCheck::CommittedFiles.new(dir).read_all(["a.rb", "b/c.txt"]))
  end

  def test_counts_each_file_it_read_once
    dir = build_repo("a.rb" => "one\n", "b.rb" => "two\n", "c.rb" => "three\n")
    files = ControlCheck::CommittedFiles.new(dir)
    files.read("a.rb")
    files.read_all(["a.rb", "b.rb"])

    assert_equal 2, files.files_read
  end

  def test_reads_a_submodule_as_empty_and_goes_on_to_the_next_file
    dir = build_repo("a.rb" => "one\n", "z.rb" => "two\n")
    git(dir, "update-index", "--add", "--cacheinfo", "160000,#{"1" * 40},m_sub")
    git(dir, "commit", "-q", "-m", "Add a submodule")

    assert_equal({ "a.rb" => "one\n", "m_sub" => "", "z.rb" => "two\n" },
                 ControlCheck::CommittedFiles.new(dir).read_all(["a.rb", "m_sub", "z.rb"]))
  end
end
