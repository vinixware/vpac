; Vile's assignment reader emits set!. Keep its ordinary lexical and accessor
; semantics for targets other than the application settings.
(import (rename (only (scheme base) set!) (set! vpac-set!)))
(define-syntax vpac-settings
  (syntax-rules ()
    ((_ assign (name group key) ...)
     (define-syntax assign
       (syntax-rules (name ...)
         ((_ name expr) (group 'key expr)) ...
         ((_ target expr) (vpac-set! target expr)))))))

(define (vpac-group apply-settings group)
  (lambda args
    (apply apply-settings args)
    (vpac-update-bindings! group args)))

(define true #t)
(define false #f)

(define-class <repository> ()
  (name #:init-keyword #:name)
  (source #:init-keyword #:source)
  (usage #:init-keyword #:usage #:init-value "all"))
(define-class <sync-repository> (<repository>))
(define-class <pkgbuild-repository> (<repository>))

(define* (sync-repo name servers #:optional (usage "all"))
  (make <sync-repository> #:name name #:source servers #:usage usage))
(define* (pkgbuild-repo name site #:optional (usage "all"))
  (make <pkgbuild-repository> #:name name #:source site #:usage usage))
(define vpac-native-repo repo)
(define-method (register-repo! (r <sync-repository>))
  (vpac-native-repo #:name (slot-ref r 'name) #:src (slot-ref r 'source) #:usage (slot-ref r 'usage)))
(define-method (register-repo! (r <pkgbuild-repository>))
  (vpac-native-repo #:name (slot-ref r 'name) #:src (slot-ref r 'source) #:type "pkgbuild" #:usage (slot-ref r 'usage)))
