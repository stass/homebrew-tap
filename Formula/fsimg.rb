# Copyright (c) 2026 Stanislav Sedov <stas@deglitch.com>
#
# SPDX-License-Identifier: BSD-2-Clause

class Fsimg < Formula
  desc "Create, list, verify and extract filesystem images without mounting"
  homepage "https://github.com/stass/fsimg"
  url "https://github.com/stass/fsimg/releases/download/v0.2.1/fsimg-0.2.1.tar.xz"
  sha256 "522c93c17229da3333409617aa74b5a39f1bc383acf8cd6b0d77af0dd3ae84ec"
  license "BSD-2-Clause"

  depends_on "pkgconf" => [:build, :test]
  depends_on "xz"
  depends_on "zstd"

  uses_from_macos "zlib"

  def install
    system "./configure", "--disable-silent-rules", "--with-zstd=yes",
           "--with-xz=yes", *std_configure_args
    system "make"
    system "make", "install"
  end

  test do
    (testpath/"tree/sub").mkpath
    (testpath/"tree/sub/hello.txt").write "hello\n"
    system bin/"fsimg", "c", "-f", "disk.img", "-F", "fat32", "-M",
           "-C", "tree", "."
    assert_match "/sub/hello.txt", shell_output("#{bin}/fsimg t -f disk.img")
    assert_equal "hello\n",
                 shell_output("#{bin}/fsimg x -O -f disk.img sub/hello.txt")
    system bin/"fsimg", "W", "-f", "disk.img"

    # The library, compiled as an embedder compiles against it.
    (testpath/"ctx.c").write <<~EOS
      #include <stdio.h>
      #include <stdlib.h>

      #include <fsimg.h>

      int
      main(void)
      {
        fsimg_options_t options;
        fsimg_ctx_t *ctx = NULL;
        fsimg_error_t error;
        fsimg_status_t status;

        fsimg_options_init(&options);
        status = fsimg_ctx_new(&options, &ctx, &error);
        printf("%s\\n", fsimg_status_string(status));
        fsimg_ctx_free(ctx);

        return (status == FSIMG_OK ? EXIT_SUCCESS : EXIT_FAILURE);
      }
    EOS
    flags = shell_output("pkgconf --cflags --libs libfsimg").split
    system ENV.cc, "ctx.c", "-o", "ctx", *flags
    system "./ctx"
  end
end
