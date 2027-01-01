;;; Personal Guix package: nvtop GPU process monitor (Intel, AMD, and NVIDIA).

(define-module (spread packages nvtop)
  #:use-module (gnu packages gl)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages ncurses)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages xdisorg)
  #:use-module (guix build-system cmake)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:export (nvtop))

(define-public nvtop
  (package
    (name "nvtop")
    (version "4.1.0")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/Syllo/nvtop/archive/refs/tags/"
             version ".tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "053sjz7igm43b6jp2w6qnydyk48az8cbcynxdnn4phgg58ckbs92"))))
    (build-system cmake-build-system)
    (arguments
     (list
      #:tests? #f
      ;; nvtop loads libdrm/libdrm_amdgpu and libnvidia-ml/libnvidia-api via
      ;; dlopen() rather than DT_NEEDED. Keep libdrm and mesa (grafted to nvda
      ;; under replace-mesa) in RUNPATH so AMD and NVIDIA backends resolve.
      #:configure-flags
      #~(list "-DNVIDIA_SUPPORT=ON"
              "-DAMDGPU_SUPPORT=ON"
              "-DINTEL_SUPPORT=ON"
              "-DBUILD_TESTING=OFF"
              (string-append "-DCMAKE_EXE_LINKER_FLAGS=-Wl,-rpath,"
                             #$(file-append (this-package-input "libdrm") "/lib") ":"
                             #$(file-append (this-package-input "mesa") "/lib")))))
    (native-inputs (list pkg-config))
    (inputs (list eudev libdrm mesa ncurses))
    (home-page "https://github.com/Syllo/nvtop")
    (synopsis "Interactive GPU process monitor")
    (description
     "NVTOP is an interactive htop-like process and utilization monitor for
AMD, Intel, and NVIDIA GPUs.")
    (license license:gpl3+)))
