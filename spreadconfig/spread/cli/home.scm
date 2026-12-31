;;; Core CLI utilities Guix Home layer (package-only tools + shared previewer).

(define-module (spread cli home)
  #:use-module (gnu home services)
  #:use-module (gnu packages admin)
  #:use-module (gnu packages aidc)
  #:use-module (gnu packages bittorrent)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages file)
  #:use-module (gnu packages image-viewers)
  #:use-module (gnu packages imagemagick)
  #:use-module (gnu packages less)
  #:use-module (gnu packages pdf)
  #:use-module (gnu packages rsync)
  #:use-module (gnu packages rust-apps)
  #:use-module (gnu packages version-control)
  #:use-module (gnu packages video)
  #:use-module (gnu packages web)
  #:use-module (gnu packages xdisorg)
  #:use-module (nongnu packages compression)
  #:use-module (spread files)
  #:use-module (spread packages bluetui)
  #:use-module (spread packages duf)
  #:use-module (spread packages go-mtpfs)
  #:export (cli-home-services))

(define (cli-home-services)
  (list
   (simple-service 'spread-cli-packages
                   home-profile-service-type
                   (list ripgrep
                         fd
                         eza
                         zoxide
                         du-dust
                         duf
                         jq
                         less
                         diff-so-fancy
                         file
                         chafa
                         ffmpegthumbnailer
                         poppler
                         imagemagick
                         7zip
                         unzip
                         unrar
                         zip
                         aria2
                         bluetui
                         fastfetch
                         ffmpeg
                         go-mtpfs
                         onefetch
                         pastel
                         qrencode
                         rsync
                         tealdeer
                         xeyes
                         yt-dlp))
   (simple-service 'spread-cli-preview-script
                   home-files-service-type
                   `((".local/bin/spread-preview-file"
                      ,(repo-link "spread/cli/preview-file.sh"))))))
