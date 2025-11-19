;; FrameNet - Animation IP Tracking Smart Contract
;; A decentralized registry for animation intellectual property ownership

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-license-expired (err u105))
(define-constant err-license-not-found (err u106))
(define-constant err-invalid-block-height (err u107))
(define-constant err-self-transfer (err u108))
(define-constant err-no-active-license (err u109))

;; Data Variables
(define-data-var ip-id-nonce uint u0)
(define-data-var total-registrations uint u0)
(define-data-var total-transfers uint u0)
(define-data-var total-licenses-granted uint u0)

;; Data Maps

;; Main IP registry storing animation work details
(define-map animation-ip-registry
  { ip-id: uint }
  {
    title: (string-ascii 100),
    description: (string-utf8 500),
    creator: principal,
    current-owner: principal,
    registration-block: uint,
    ip-type: (string-ascii 50),
    metadata-uri: (optional (string-ascii 256)),
    is-active: bool
  }
)

;; Ownership tracking
(define-map ip-ownership
  { ip-id: uint }
  { owner: principal }
)

;; Transfer history tracking
(define-map transfer-history
  { ip-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    block-height: uint,
    timestamp: uint
  }
)

;; Track number of transfers per IP
(define-map ip-transfer-count
  { ip-id: uint }
  { count: uint }
)

;; License management
(define-map active-licenses
  { ip-id: uint, licensee: principal }
  {
    licensor: principal,
    license-terms: (string-utf8 300),
    granted-at: uint,
    expires-at: uint,
    is-revoked: bool
  }
)

;; Track creator's works
(define-map creator-portfolio
  { creator: principal, index: uint }
  { ip-id: uint }
)

;; Track count of works per creator
(define-map creator-work-count
  { creator: principal }
  { count: uint }
)

;; Reverse lookup for IP validation
(define-map ip-exists
  { ip-id: uint }
  { exists: bool }
)

;; Private Functions

(define-private (increment-nonce)
  (let ((current-nonce (var-get ip-id-nonce)))
    (var-set ip-id-nonce (+ current-nonce u1))
    current-nonce
  )
)

(define-private (is-valid-ip (ip-id uint))
  (default-to false (get exists (map-get? ip-exists { ip-id: ip-id })))
)

(define-private (get-current-owner (ip-id uint))
  (get owner (map-get? ip-ownership { ip-id: ip-id }))
)

(define-private (is-owner (ip-id uint) (caller principal))
  (match (get-current-owner ip-id)
    owner-principal (is-eq owner-principal caller)
    false
  )
)

(define-private (record-transfer (ip-id uint) (from principal) (to principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? ip-transfer-count { ip-id: ip-id }))))
      (new-count (+ current-count u1))
      (current-block stacks-block-height)
    )
    (map-set transfer-history
      { ip-id: ip-id, transfer-index: current-count }
      {
        from: from,
        to: to,
        block-height: current-block,
        timestamp: current-block
      }
    )
    (map-set ip-transfer-count { ip-id: ip-id } { count: new-count })
    (var-set total-transfers (+ (var-get total-transfers) u1))
    (ok true)
  )
)

(define-private (add-to-creator-portfolio (creator principal) (ip-id uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? creator-work-count { creator: creator }))))
    )
    (map-set creator-portfolio
      { creator: creator, index: current-count }
      { ip-id: ip-id }
    )
    (map-set creator-work-count { creator: creator } { count: (+ current-count u1) })
    (ok true)
  )
)

;; Public Functions

;; Register new animation IP
(define-public (register-animation-ip 
  (title (string-ascii 100))
  (description (string-utf8 500))
  (ip-type (string-ascii 50))
  (metadata-uri (optional (string-ascii 256))))
  (let
    (
      (new-ip-id (increment-nonce))
      (caller tx-sender)
    )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    
    (map-set animation-ip-registry
      { ip-id: new-ip-id }
      {
        title: title,
        description: description,
        creator: caller,
        current-owner: caller,
        registration-block: stacks-block-height,
        ip-type: ip-type,
        metadata-uri: metadata-uri,
        is-active: true
      }
    )
    
    (map-set ip-ownership { ip-id: new-ip-id } { owner: caller })
    (map-set ip-exists { ip-id: new-ip-id } { exists: true })
    (map-set ip-transfer-count { ip-id: new-ip-id } { count: u0 })
    
    (unwrap-panic (add-to-creator-portfolio caller new-ip-id))
    (var-set total-registrations (+ (var-get total-registrations) u1))
    
    (ok new-ip-id)
  )
)

;; Transfer ownership of animation IP
(define-public (transfer-ownership (ip-id uint) (new-owner principal))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-valid-ip ip-id) err-not-found)
    (asserts! (is-owner ip-id caller) err-unauthorized)
    (asserts! (not (is-eq caller new-owner)) err-self-transfer)
    
    (match (map-get? animation-ip-registry { ip-id: ip-id })
      ip-data
        (begin
          (map-set animation-ip-registry
            { ip-id: ip-id }
            (merge ip-data { current-owner: new-owner })
          )
          (map-set ip-ownership { ip-id: ip-id } { owner: new-owner })
          (unwrap-panic (record-transfer ip-id caller new-owner))
          (ok true)
        )
      err-not-found
    )
  )
)

;; Grant license to use animation IP
(define-public (grant-license
  (ip-id uint)
  (licensee principal)
  (license-terms (string-utf8 300))
  (duration-blocks uint))
  (let
    (
      (caller tx-sender)
      (expires-at (+ stacks-block-height duration-blocks))
    )
    (asserts! (is-valid-ip ip-id) err-not-found)
    (asserts! (is-owner ip-id caller) err-unauthorized)
    (asserts! (> duration-blocks u0) err-invalid-block-height)
    (asserts! (not (is-eq caller licensee)) err-invalid-input)
    
    (map-set active-licenses
      { ip-id: ip-id, licensee: licensee }
      {
        licensor: caller,
        license-terms: license-terms,
        granted-at: stacks-block-height,
        expires-at: expires-at,
        is-revoked: false
      }
    )
    
    (var-set total-licenses-granted (+ (var-get total-licenses-granted) u1))
    (ok expires-at)
  )
)

;; Revoke an active license
(define-public (revoke-license (ip-id uint) (licensee principal))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-valid-ip ip-id) err-not-found)
    (asserts! (is-owner ip-id caller) err-unauthorized)
    
    (match (map-get? active-licenses { ip-id: ip-id, licensee: licensee })
      license-data
        (begin
          (map-set active-licenses
            { ip-id: ip-id, licensee: licensee }
            (merge license-data { is-revoked: true })
          )
          (ok true)
        )
      err-license-not-found
    )
  )
)

;; Update IP metadata URI
(define-public (update-metadata-uri (ip-id uint) (new-uri (string-ascii 256)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-valid-ip ip-id) err-not-found)
    (asserts! (is-owner ip-id caller) err-unauthorized)
    
    (match (map-get? animation-ip-registry { ip-id: ip-id })
      ip-data
        (begin
          (map-set animation-ip-registry
            { ip-id: ip-id }
            (merge ip-data { metadata-uri: (some new-uri) })
          )
          (ok true)
        )
      err-not-found
    )
  )
)

;; Deactivate an IP (soft delete)
(define-public (deactivate-ip (ip-id uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-valid-ip ip-id) err-not-found)
    (asserts! (is-owner ip-id caller) err-unauthorized)
    
    (match (map-get? animation-ip-registry { ip-id: ip-id })
      ip-data
        (begin
          (map-set animation-ip-registry
            { ip-id: ip-id }
            (merge ip-data { is-active: false })
          )
          (ok true)
        )
      err-not-found
    )
  )
)

;; Reactivate an IP
(define-public (reactivate-ip (ip-id uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-valid-ip ip-id) err-not-found)
    (asserts! (is-owner ip-id caller) err-unauthorized)
    
    (match (map-get? animation-ip-registry { ip-id: ip-id })
      ip-data
        (begin
          (map-set animation-ip-registry
            { ip-id: ip-id }
            (merge ip-data { is-active: true })
          )
          (ok true)
        )
      err-not-found
    )
  )
)

;; Read-Only Functions

;; Get complete IP details
(define-read-only (get-ip-details (ip-id uint))
  (ok (map-get? animation-ip-registry { ip-id: ip-id }))
)

;; Get current owner of IP
(define-read-only (get-owner (ip-id uint))
  (ok (map-get? ip-ownership { ip-id: ip-id }))
)

;; Get transfer history for specific transfer
(define-read-only (get-transfer-record (ip-id uint) (transfer-index uint))
  (ok (map-get? transfer-history { ip-id: ip-id, transfer-index: transfer-index }))
)

;; Get total transfers for an IP
(define-read-only (get-transfer-count (ip-id uint))
  (ok (map-get? ip-transfer-count { ip-id: ip-id }))
)

;; Get license information
(define-read-only (get-license-info (ip-id uint) (licensee principal))
  (ok (map-get? active-licenses { ip-id: ip-id, licensee: licensee }))
)

;; Check if license is currently valid
(define-read-only (is-license-valid (ip-id uint) (licensee principal))
  (match (map-get? active-licenses { ip-id: ip-id, licensee: licensee })
    license-data
      (ok (and 
        (not (get is-revoked license-data))
        (< stacks-block-height (get expires-at license-data))
      ))
    (ok false)
  )
)

;; Get creator's work by index
(define-read-only (get-creator-work (creator principal) (index uint))
  (ok (map-get? creator-portfolio { creator: creator, index: index }))
)

;; Get total works by creator
(define-read-only (get-creator-work-count (creator principal))
  (ok (map-get? creator-work-count { creator: creator }))
)

;; Get total registrations in the system
(define-read-only (get-total-registrations)
  (ok (var-get total-registrations))
)

;; Get total transfers in the system
(define-read-only (get-total-transfers)
  (ok (var-get total-transfers))
)

;; Get total licenses granted
(define-read-only (get-total-licenses)
  (ok (var-get total-licenses-granted))
)

;; Check if IP exists
(define-read-only (check-ip-exists (ip-id uint))
  (ok (is-valid-ip ip-id))
)

;; Verify ownership
(define-read-only (verify-ownership (ip-id uint) (claimed-owner principal))
  (ok (is-owner ip-id claimed-owner))
)

;; Get current nonce (next IP ID)
(define-read-only (get-current-nonce)
  (ok (var-get ip-id-nonce))
)

;; Get IP basic info (title and creator)
(define-read-only (get-ip-basic-info (ip-id uint))
  (match (map-get? animation-ip-registry { ip-id: ip-id })
    ip-data
      (ok {
        title: (get title ip-data),
        creator: (get creator ip-data),
        current-owner: (get current-owner ip-data),
        is-active: (get is-active ip-data)
      })
    err-not-found
  )
)

;; Check if caller is owner
(define-read-only (am-i-owner (ip-id uint))
  (ok (is-owner ip-id tx-sender))
)

;; Get IP type
(define-read-only (get-ip-type (ip-id uint))
  (match (map-get? animation-ip-registry { ip-id: ip-id })
    ip-data (ok (some (get ip-type ip-data)))
    (ok none)
  )
)

;; Get registration block
(define-read-only (get-registration-block (ip-id uint))
  (match (map-get? animation-ip-registry { ip-id: ip-id })
    ip-data (ok (some (get registration-block ip-data)))
    (ok none)
  )
)

;; Get metadata URI
(define-read-only (get-metadata-uri (ip-id uint))
  (match (map-get? animation-ip-registry { ip-id: ip-id })
    ip-data (ok (get metadata-uri ip-data))
    (ok none)
  )
)

;; title: animation-ip-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

