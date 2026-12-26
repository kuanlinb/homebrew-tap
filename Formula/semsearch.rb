class Semsearch < Formula
  desc "Find files and apps on your Mac by describing them, in any language"
  homepage "https://github.com/kuanlinb/semsearch"
  url "https://github.com/kuanlinb/semsearch/archive/refs/tags/v0.1.10.tar.gz"
  sha256 "0297df2064a015fa16ce9ee66d54afb947c442b6817906f6cc163d5eb6912448"
  license "MIT"

  bottle do
    root_url "https://github.com/kuanlinb/homebrew-tap/releases/download/semsearch-0.1.10"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:   "d0284cf7137b1fbebbba6d9679a8d80915119c81ca0f3cd0ab08fd492f478099"
    sha256 cellar: :any_skip_relocation, arm64_sequoia: "15bb1a35b8e92117e83e17e496ea639ca58553849d3590e1c3491ccb0511fa19"
  end

  depends_on arch: :arm64
  depends_on macos: :sonoma
  depends_on "python@3.12"

  def install
    libexec.install Dir["*"]
    # Compile the Swift programs here, so the bottle carries them and
    # semsearch-install needs no Command Line Tools
    system libexec/"mac/build.sh", libexec/"prebuilt"
    cp libexec/"VERSION", libexec/"prebuilt"
    # The helpers the search service runs (OCR, file watcher), so they keep working right
    # after `brew upgrade`, before semsearch-install runs again
    (libexec/"bin").mkpath
    cp libexec/"prebuilt/semsearch-ocr", libexec/"bin"
    cp libexec/"prebuilt/semsearch-fswatch", libexec/"bin"
    # The Python environment lives outside the versioned keg, so `brew upgrade` keeps it
    # (semsearch-install creates it)
    ln_s var/"semsearch/venv", libexec/".venv"
    # The app runs from opt_libexec, a path that stays the same across upgrades
    python = formula_opt_libexec("python@3.12")/"bin"
    %w[install uninstall].each do |action|
      (bin/"semsearch-#{action}").write <<~SH
        #!/bin/zsh
        export PATH="#{python}:$PATH" SEMSEARCH_BREW=1
        exec "#{opt_libexec}/#{action}.sh" "$@"
      SH
    end
  end

  def caveats
    <<~EOS
      Finish the install (sets up the app, downloads the model on first run, starts it at login):
        semsearch-install
      Run it again after `brew upgrade semsearch`.
      To remove SemSearch, run `semsearch-uninstall` before `brew uninstall semsearch`.
    EOS
  end

  test do
    assert_predicate libexec/"install.sh", :executable?
    assert_predicate libexec/"prebuilt/SemSearch", :executable?
    assert_predicate libexec/"bin/semsearch-ocr", :executable?
    assert_predicate libexec/".venv", :symlink?
    system formula_opt_libexec("python@3.12")/"bin/python3", "-c",
           "import ast; ast.parse(open('#{libexec}/semsearch/search.py').read())"
  end
end
