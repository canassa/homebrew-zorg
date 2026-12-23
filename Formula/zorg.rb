# Rendered by .github/workflows/release.yml in canassa/zorg; do not edit in the tap.
class Zorg < Formula
  desc "Zig compiler fork with a self-hosted AArch64 backend"
  homepage "https://github.com/canassa/zorg"
  version "0.17.1-zorg.10"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+-zorg\.\d+)$/i)
    strategy :github_latest
  end

  on_macos do
    depends_on arch: :arm64

    on_arm do
      url "https://github.com/canassa/zorg/releases/download/v0.17.1-zorg.10/zorg-aarch64-macos-0.17.1-zorg.10.tar.xz"
      sha256 "c6bae768f8d0321681325a3ee70763819513ea03e57af4ea0272290357763ca8"
    end
  end
  on_linux do
    on_arm do
      url "https://github.com/canassa/zorg/releases/download/v0.17.1-zorg.10/zorg-aarch64-linux-0.17.1-zorg.10.tar.xz"
      sha256 "bcf1d317148867a97e3091b548c6aa462f88405b8d2cdf26d6b1c5e0629f2a24"
    end
    on_intel do
      url "https://github.com/canassa/zorg/releases/download/v0.17.1-zorg.10/zorg-x86_64-linux-0.17.1-zorg.10.tar.xz"
      sha256 "535c001682a4da5e10ed97a4123b39c5b83bac30d00a72095a14306364c87cc0"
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
