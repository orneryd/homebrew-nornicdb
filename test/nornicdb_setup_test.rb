# typed: strict
# frozen_string_literal: true

require "minitest/autorun"
require "stringio"
require "tmpdir"
require_relative "../scripts/nornicdb-setup"

class NornicdbSetupTest < Minitest::Test
  def setup
    @root = Dir.mktmpdir("nornicdb-setup-test-")
    @setup = NornicdbSetup.new("#{@root}/etc", "#{@root}/var")
    @setup.define_singleton_method(:interactive_install?) { false }
    @config_path = "#{@root}/etc/nornicdb/config.yaml"
  end

  def teardown
    FileUtils.remove_entry(@root)
  end

  def test_unattended_install_writes_private_standard_config
    capture_io { @setup.run_first_run_setup }
    config = YAML.load_file(@config_path)
    assert_equal "127.0.0.1", config.fetch("server").fetch("host")
    assert_equal "none", config.fetch("server").fetch("auth")
    assert_equal false, config.fetch("auth").fetch("enabled")
    assert_equal true, config.fetch("embedding").fetch("enabled")
    assert_equal false, config.fetch("heimdall").fetch("enabled")
    assert_equal "#{@root}/var/nornicdb", config.fetch("database").fetch("data_dir")
    refute_empty config.fetch("auth").fetch("jwt_secret")
    assert_equal 0600, File.stat(@config_path).mode & 0777
  end

  def test_unattended_upgrade_preserves_existing_config
    FileUtils.mkdir_p(File.dirname(@config_path))
    File.write(@config_path, "existing configuration\n")
    capture_io { @setup.run_first_run_setup }
    assert_equal "existing configuration\n", File.read(@config_path)
  end

  def test_interactive_profiles_keep_auth_encryption_and_download_choices
    {
      "1\nn\nn\n"                               => [false, false],
      "3\ny\nalice\nsecret\ny\npassphrase\nn\n" => [true, true],
    }.each do |answers, (advanced, authenticated)|
      FileUtils.rm_f(@config_path)
      @setup.define_singleton_method(:interactive_install?) { true }
      @setup.define_singleton_method(:ask_secret) { |_prompt| $stdin.gets.strip }
      previous_input = $stdin
      $stdin = StringIO.new(answers)
      begin
        capture_io { @setup.run_first_run_setup }
      ensure
        $stdin = previous_input
      end
      config = YAML.load_file(@config_path)
      assert_equal advanced, config.fetch("heimdall").fetch("enabled")
      assert_equal advanced, config.fetch("embedding").fetch("enabled")
      assert_equal authenticated, config.fetch("auth").fetch("enabled")
      if authenticated
        assert_equal "alice:secret", config.fetch("server").fetch("auth")
        assert_equal "passphrase", config.fetch("database").fetch("encryption_password")
      end
    end
  end
end
