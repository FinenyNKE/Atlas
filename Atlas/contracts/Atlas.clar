;; Atlas - Bitcoin-Powered Protocol for Decentralized Resource Distribution and Community Building
;; A smart contract for transparent resource allocation with resolution tracking and collective governance

;; Constants
(define-constant ATLAS-OPERATOR tx-sender)
(define-constant RESOLUTION-CYCLE u1008) ;; ~7 days in blocks
(define-constant MIN-CONTRIBUTOR-STAKE u1000000) ;; Minimum tokens to submit resource resolution
(define-constant ERR-PERMISSION-DENIED (err u100))
(define-constant ERR-RESOLUTION-NOT-FOUND (err u101))
(define-constant ERR-CYCLE-EXPIRED (err u102))
(define-constant ERR-CONTRIBUTOR-ALREADY-SIGNED (err u103))
(define-constant ERR-INSUFFICIENT-CONTRIBUTOR-STAKE (err u104))
(define-constant ERR-INVALID-RESOLUTION-CLASS (err u105))

;; Data Maps
(define-map resource-resolutions
  { resolution-number: uint }
  {
    author: principal,
    resolution-heading: (string-ascii 256),
    resolution-description: (string-ascii 1024),
    affirmative-tally: uint,
    negative-tally: uint,
    created-height: uint,
    closing-height: uint,
    resolution-outcome: (string-ascii 16),
    resolution-class: (string-ascii 32),
    auxiliary-data: (optional (buff 256))
  }
)

(define-map contributor-signatures
  { resolution-number: uint, contributor: principal }
  { signature-stance: (string-ascii 8), signature-magnitude: uint }
)

(define-map contributor-stakes
  { contributor: principal }
  { stake-total: uint, stake-timestamp: uint }
)

(define-map resource-reserve
  { reserve-account: principal }
  { reserve-total: uint }
)

;; Data Variables
(define-data-var resolution-index uint u0)
(define-data-var aggregate-staked uint u0)

;; Get next resolution number
(define-private (get-next-resolution-number)
  (let ((index (var-get resolution-index)))
    (var-set resolution-index (+ index u1))
    index
  )
)

;; Submit a new resource resolution
(define-public (submit-resource-resolution (heading (string-ascii 256)) (description (string-ascii 1024)) (class (string-ascii 32)))
  (let (
    (author-stake (default-to u0 (get stake-total (map-get? contributor-stakes { contributor: tx-sender }))))
    (rnum (get-next-resolution-number))
    (closing-time (+ burn-block-height RESOLUTION-CYCLE))
  )
    (asserts! (>= author-stake MIN-CONTRIBUTOR-STAKE) ERR-INSUFFICIENT-CONTRIBUTOR-STAKE)
    (asserts! (or (is-eq class "community-grant") (is-eq class "development-fund") (is-eq class "ecosystem-support")) ERR-INVALID-RESOLUTION-CLASS)
    (map-insert resource-resolutions
      { resolution-number: rnum }
      {
        author: tx-sender,
        resolution-heading: heading,
        resolution-description: description,
        affirmative-tally: u0,
        negative-tally: u0,
        created-height: burn-block-height,
        closing-height: closing-time,
        resolution-outcome: "open",
        resolution-class: class,
        auxiliary-data: none
      }
    )
    (ok rnum)
  )
)

;; Register contributor stake
(define-public (register-contributor-stake (amount uint))
  (let ((current-stake (default-to u0 (get stake-total (map-get? contributor-stakes { contributor: tx-sender })))))
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set contributor-stakes
      { contributor: tx-sender }
      { stake-total: (+ current-stake amount), stake-timestamp: burn-block-height }
    )
    (var-set aggregate-staked (+ (var-get aggregate-staked) amount))
    (ok true)
  )
)

;; Sign a resource resolution
(define-public (sign-resolution (resolution-number uint) (signature-stance (string-ascii 8)))
  (let (
    (resolution (unwrap! (map-get? resource-resolutions { resolution-number: resolution-number }) ERR-RESOLUTION-NOT-FOUND))
    (contributor-stake (default-to u0 (get stake-total (map-get? contributor-stakes { contributor: tx-sender }))))
    (previous-signature (map-get? contributor-signatures { resolution-number: resolution-number, contributor: tx-sender }))
  )
    (asserts! (is-eq (get resolution-outcome resolution) "open") ERR-CYCLE-EXPIRED)
    (asserts! (< burn-block-height (get closing-height resolution)) ERR-CYCLE-EXPIRED)
    (asserts! (is-none previous-signature) ERR-CONTRIBUTOR-ALREADY-SIGNED)
    (asserts! (> contributor-stake u0) ERR-INSUFFICIENT-CONTRIBUTOR-STAKE)
    (asserts! (or (is-eq signature-stance "endorse") (is-eq signature-stance "reject")) ERR-RESOLUTION-NOT-FOUND)
    
    (if (is-eq signature-stance "endorse")
      (map-set resource-resolutions
        { resolution-number: resolution-number }
        (merge resolution { affirmative-tally: (+ (get affirmative-tally resolution) contributor-stake) })
      )
      (map-set resource-resolutions
        { resolution-number: resolution-number }
        (merge resolution { negative-tally: (+ (get negative-tally resolution) contributor-stake) })
      )
    )
    
    (map-insert contributor-signatures
      { resolution-number: resolution-number, contributor: tx-sender }
      { signature-stance: signature-stance, signature-magnitude: contributor-stake }
    )
    (ok true)
  )
)

;; Finalize resource resolution cycle
(define-public (finalize-resolution-cycle (resolution-number uint))
  (let ((resolution (unwrap! (map-get? resource-resolutions { resolution-number: resolution-number }) ERR-RESOLUTION-NOT-FOUND)))
    (asserts! (>= burn-block-height (get closing-height resolution)) ERR-CYCLE-EXPIRED)
    (asserts! (is-eq (get resolution-outcome resolution) "open") ERR-RESOLUTION-NOT-FOUND)
    
    (if (> (get affirmative-tally resolution) (get negative-tally resolution))
      (map-set resource-resolutions
        { resolution-number: resolution-number }
        (merge resolution { resolution-outcome: "approved" })
      )
      (map-set resource-resolutions
        { resolution-number: resolution-number }
        (merge resolution { resolution-outcome: "denied" })
      )
    )
    (ok true)
  )
)

;; Withdraw contributor stake
(define-public (withdraw-contributor-stake (amount uint))
  (let ((stake-record (unwrap! (map-get? contributor-stakes { contributor: tx-sender }) ERR-INSUFFICIENT-CONTRIBUTOR-STAKE)))
    (asserts! (>= (get stake-total stake-record) amount) ERR-INSUFFICIENT-CONTRIBUTOR-STAKE)
    (try! (stx-transfer? amount (as-contract tx-sender) tx-sender))
    (map-set contributor-stakes
      { contributor: tx-sender }
      { stake-total: (- (get stake-total stake-record) amount), stake-timestamp: (get stake-timestamp stake-record) }
    )
    (var-set aggregate-staked (- (var-get aggregate-staked) amount))
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-resolution-data (resolution-number uint))
  (map-get? resource-resolutions { resolution-number: resolution-number })
)

(define-read-only (get-contributor-signature (resolution-number uint) (contributor principal))
  (map-get? contributor-signatures { resolution-number: resolution-number, contributor: contributor })
)

(define-read-only (get-contributor-stake (contributor principal))
  (map-get? contributor-stakes { contributor: contributor })
)

(define-read-only (get-aggregate-staked)
  (var-get aggregate-staked)
)

(define-read-only (get-total-resolutions)
  (var-get resolution-index)
)