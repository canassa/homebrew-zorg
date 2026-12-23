# Rendered by .github/workflows/release.yml in canassa/zorg; do not edit in the tap.
class Zorg < Formula
  desc "Zig compiler fork with a self-hosted AArch64 backend"
  homepage "https://github.com/canassa/zorg"
  version "0.17.1-zorg.11"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+-zorg\.\d+)$/i)
    strategy :github_latest
  end

  on_macos do
    depends_on arch: :arm64

    on_arm do
      url "https://github.com/canassa/zorg/releases/download/v0.17.1-zorg.11/zorg-aarch64-macos-0.17.1-zorg.11.tar.xz"
      sha256 "8e03264806960ff06b07aa77d97b6c0b7077e884187a19395e6d74779c9dc84d"
    end
  end
  on_linux do
    on_arm do
      url "https://github.com/canassa/zorg/releases/download/v0.17.1-zorg.11/zorg-aarch64-linux-0.17.1-zorg.11.tar.xz"
      sha256 "a8ed7fa7b608cf9f74311c469f34b9ba7cccb0bacb17ccf9caf896811d8b71ec"
    end
    on_intel do
      url "https://github.com/canassa/zorg/releases/download/v0.17.1-zorg.11/zorg-x86_64-linux-0.17.1-zorg.11.tar.xz"
      sha256 "ed0bd55f65366d36691184927eab37c9b0859aa4aebd98ad8136ce2da5443401"
    end
  end

  # Keep the bundled std, libc and headers exactly as shipped.
  skip_clean "libexec"

  def install
    # Flat tarball: zorg, lib/, LICENSE, README.md. zorg resolves the symlink
    # to libexec/zorg and finds libexec/lib.
    libexec.install Dir["*"]
    bin.install_symlink libexec/"zorg"
  end

  test do
    ENV["ZORG_GLOBAL_CACHE_DIR"] = (testpath/"cache").to_s
    assert_equal version.to_s.sub("-zorg.", "+zorg."), shell_output("#{bin}/zorg version").strip
    assert_match "#{libexec}/lib", shell_output("#{bin}/zorg env")

    (testpath/"hello.zig").write <<~ZIG
      const std = @import("std");
      pub fn main(init: std.process.Init) !void {
          try std.Io.File.stdout().writeStreamingAll(init.io, "Hello, world!");
      }
    ZIG
    system bin/"zorg", "build-exe", "hello.zig", "-fllvm"
    assert_equal "Hello, world!", shell_output("./hello")
    if Hardware::CPU.arm?
      system bin/"zorg", "build-exe", "hello.zig", "-fno-llvm", "--name", "hello-self"
      assert_equal "Hello, world!", shell_output("./hello-self")
    end

    ENV.delete "CPATH"
    (testpath/"hello.c").write "#include <stdio.h>\nint main(void) { fputs(\"hi\", stdout); return 0; }\n"
    system bin/"zorg", "cc", "hello.c", "-o", "hello-c"
    assert_equal "hi", shell_output("./hello-c")
  end
end
