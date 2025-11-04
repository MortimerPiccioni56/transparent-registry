;; Registry Verifier Contract
;; Verifies claims and signatures related to registry operations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-signature (err u103))
(define-constant err-expired-claim (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-claim (err u106))

;; Data Variables
(define-data-var claim-nonce uint u0)
(define-data-var registry-active bool true)

;; Data Maps
(define-map claims
  { claim-id: uint }
  {
    issuer: principal,
    subject: principal,
    claim-hash: (buff 32),
    timestamp: uint,
    expiry: uint,
    verified: bool,
    revoked: bool
  }
)

(define-map signatures
  { claim-id: uint, signer: principal }
  {
    signature: (buff 65),
    signed-at: uint,
    valid: bool
  }
)

(define-map verifiers
  { verifier: principal }
  { authorized: bool, added-at: uint }
)

(define-map subject-claims
  { subject: principal, index: uint }
  { claim-id: uint }
)

(define-map subject-claim-count
  { subject: principal }
  { count: uint }
)

;; Read-only functions
(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

(define-read-only (get-signature (claim-id uint) (signer principal))
  (map-get? signatures { claim-id: claim-id, signer: signer })
)

(define-read-only (is-verifier (verifier principal))
  (default-to false
    (get authorized (map-get? verifiers { verifier: verifier }))
  )
)

(define-read-only (is-claim-valid (claim-id uint))
  (match (get-claim claim-id)
    claim-data
      (and
        (get verified claim-data)
        (not (get revoked claim-data))
        (< burn-block-height (get expiry claim-data))
      )
    false
  )
)

(define-read-only (get-claim-count (subject principal))
  (default-to u0
    (get count (map-get? subject-claim-count { subject: subject }))
  )
)

(define-read-only (get-subject-claim (subject principal) (index uint))
  (map-get? subject-claims { subject: subject, index: index })
)

(define-read-only (is-registry-active)
  (var-get registry-active)
)

(define-read-only (get-current-nonce)
  (var-get claim-nonce)
)

;; Private functions
(define-private (increment-nonce)
  (let ((current (var-get claim-nonce)))
    (var-set claim-nonce (+ current u1))
    current
  )
)

;; Public functions
(define-public (register-claim (subject principal) (claim-hash (buff 32)) (expiry uint))
  (let
    (
      (claim-id (increment-nonce))
      (current-count (get-claim-count subject))
    )
    (asserts! (var-get registry-active) err-unauthorized)
    (asserts! (> expiry burn-block-height) err-invalid-claim)
    
    (map-set claims
      { claim-id: claim-id }
      {
        issuer: tx-sender,
        subject: subject,
        claim-hash: claim-hash,
        timestamp: burn-block-height,
        expiry: expiry,
        verified: false,
        revoked: false
      }
    )
    
    (map-set subject-claims
      { subject: subject, index: current-count }
      { claim-id: claim-id }
    )
    
    (map-set subject-claim-count
      { subject: subject }
      { count: (+ current-count u1) }
    )
    
    (ok claim-id)
  )
)

(define-public (verify-claim (claim-id uint))
  (let ((claim-data (unwrap! (get-claim claim-id) err-not-found)))
    (asserts! (is-verifier tx-sender) err-unauthorized)
    (asserts! (not (get revoked claim-data)) err-invalid-claim)
    (asserts! (< burn-block-height (get expiry claim-data)) err-expired-claim)
    
    (map-set claims
      { claim-id: claim-id }
      (merge claim-data { verified: true })
    )
    
    (ok true)
  )
)

(define-public (revoke-claim (claim-id uint))
  (let ((claim-data (unwrap! (get-claim claim-id) err-not-found)))
    (asserts!
      (or
        (is-eq tx-sender (get issuer claim-data))
        (is-eq tx-sender contract-owner)
      )
      err-unauthorized
    )
    
    (map-set claims
      { claim-id: claim-id }
      (merge claim-data { revoked: true })
    )
    
    (ok true)
  )
)

(define-public (add-signature (claim-id uint) (signature (buff 65)))
  (let ((claim-data (unwrap! (get-claim claim-id) err-not-found)))
    (asserts! (var-get registry-active) err-unauthorized)
    (asserts! (not (get revoked claim-data)) err-invalid-claim)
    
    (map-set signatures
      { claim-id: claim-id, signer: tx-sender }
      {
        signature: signature,
        signed-at: burn-block-height,
        valid: true
      }
    )
    
    (ok true)
  )
)

(define-public (invalidate-signature (claim-id uint) (signer principal))
  (let
    (
      (claim-data (unwrap! (get-claim claim-id) err-not-found))
      (sig-data (unwrap! (get-signature claim-id signer) err-not-found))
    )
    (asserts!
      (or
        (is-eq tx-sender (get issuer claim-data))
        (is-eq tx-sender contract-owner)
        (is-eq tx-sender signer)
      )
      err-unauthorized
    )
    
    (map-set signatures
      { claim-id: claim-id, signer: signer }
      (merge sig-data { valid: false })
    )
    
    (ok true)
  )
)

(define-public (add-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set verifiers
      { verifier: verifier }
      { authorized: true, added-at: burn-block-height }
    )
    
    (ok true)
  )
)

(define-public (remove-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set verifiers
      { verifier: verifier }
      { authorized: false, added-at: burn-block-height }
    )
    
    (ok true)
  )
)

(define-public (toggle-registry)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set registry-active (not (var-get registry-active)))
    (ok (var-get registry-active))
  )
)

;; title: registry-verifier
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

