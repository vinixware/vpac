(defpkgbuild schemesplit
  #:pkgname '("schemesplit" "schemesplit-doc")
  #:pkgver "3.2"
  #:pkgrel 1
  #:pkgdesc "a split package built from one Scheme recipe"
  #:arch '(#:any)
  #:license "MIT"
  #:source '("shared.txt")
  #:b2sums '("f7d65eb3c70eddb9257e9539ab502e85fa754f5a7389631fd3171d944dc6fa466f73f525feaa8e83f5126a29e77fdf4774b3e27f99c4da23a86e7bda5041b92f")
  #:package
  (lambda ()
    (run "install" "-Dm644" "shared.txt"
         (string-append (pkgdir) "/root-of-" (this-pkg)))))
