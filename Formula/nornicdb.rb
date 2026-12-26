class Nornicdb < Formula
  desc "Graph, vector, and historical truth in one database"
  homepage "https://github.com/orneryd/NornicDB"
  url "https://github.com/orneryd/NornicDB/releases/download/v1.5.6/nornicdb-darwin-arm64.tar.gz"
  sha256 "271b566ebc266828f700ecadd13604e945af1ce705dba27a468fc54002ce3e5b"
  license "MIT"

  depends_on :macos

  on_macos do
    on_arm do
      url "https://github.com/orneryd/NornicDB/releases/download/v1.5.6/nornicdb-darwin-arm64.tar.gz"
      sha256 "271b566ebc266828f700ecadd13604e945af1ce705dba27a468fc54002ce3e5b"
    end

    on_intel do
      url "https://github.com/orneryd/NornicDB/releases/download/v1.5.6/nornicdb-darwin-amd64.tar.gz"
      sha256 "95d0c4742dea8a891850b4e4daf5110e2ff3a171df9746cb398db0fa55445dd7"
    end
  end

  def install
    bin.install "nornicdb"
    cp tap.path/"scripts/nornicdb-setup.rb", "nornicdb-setup.rb"
    libexec.install "nornicdb-setup.rb"
  end

  post_install_steps do
    mkdir_p "nornicdb/models", base: :var
    mkdir_p "log/nornicdb", base: :var
    mkdir_p "nornicdb", base: :etc
    run "/usr/bin/ruby",
        args:           ["{{libexec}}/nornicdb-setup.rb", "{{etc}}", "{{var}}"],
        print_stdout:   true,
        writable_paths: ["{{etc}}/nornicdb", "{{var}}/nornicdb"],
        network_access: true
  end

  service do
    run [opt_bin/"nornicdb", "serve", "--config", etc/"nornicdb/config.yaml"]
    keep_alive true
    working_dir var/"nornicdb"
    log_path var/"log/nornicdb/nornicdb.log"
    error_log_path var/"log/nornicdb/nornicdb.err.log"
    environment_variables NORNICDB_MODELS_DIR: (var/"nornicdb/models").to_s
  end

  def caveats
    <<~EOS
      NornicDB configuration:
        #{etc}/nornicdb/config.yaml

      Data directory:
        #{var}/nornicdb

      Local model directory:
        #{var}/nornicdb/models

      To rerun the Homebrew first-run setup:
        rm #{etc}/nornicdb/config.yaml
        brew postinstall nornicdb

      Start NornicDB as a service:
        brew services start nornicdb

      Open the web UI:
        http://localhost:7474
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/nornicdb version")
  end
end
