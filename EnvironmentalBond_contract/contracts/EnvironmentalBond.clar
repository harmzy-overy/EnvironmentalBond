;; title: EnvironmentalBond
;; version: 1.0.0
;; summary: Multi-signature wallet for environmental cleanup requiring agency and contractor approval
;; description: This contract manages funds for environmental cleanup projects with a 2-of-2
;;              multi-sig mechanism between an environmental agency and a contractor.

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-AGENCY (err u101))
(define-constant ERR-NOT-CONTRACTOR (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-TRANSACTION-NOT-FOUND (err u105))
(define-constant ERR-ALREADY-SIGNED (err u106))
(define-constant ERR-NOT-ENOUGH-SIGNATURES (err u107))
(define-constant ERR-ALREADY-EXECUTED (err u108))
(define-constant ERR-INVALID-RECIPIENT (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))
(define-constant ERR-ALREADY-INITIALIZED (err u111))

;; Data variables
(define-data-var agency principal tx-sender)
(define-data-var contractor principal tx-sender)
(define-data-var initialized bool false)
(define-data-var transaction-nonce uint u0)

;; Data maps
;; Transaction structure: amount, recipient, executed status, description
(define-map transactions
  uint
  {
    amount: uint,
    recipient: principal,
    executed: bool,
    description: (string-ascii 256),
    created-at: uint
  }
)

;; Track signatures: transaction-id -> principal -> bool
(define-map signatures
  { tx-id: uint, signer: principal }
  bool
)

;; Read-only functions

;; Get agency address
(define-read-only (get-agency)
  (var-get agency)
)

;; Get contractor address
(define-read-only (get-contractor)
  (var-get contractor)
)

;; Get contract balance
(define-read-only (get-balance)
  (stx-get-balance (as-contract tx-sender))
)

;; Get transaction details
(define-read-only (get-transaction (tx-id uint))
  (map-get? transactions tx-id)
)

;; Check if a principal has signed a transaction
(define-read-only (has-signed (tx-id uint) (signer principal))
  (default-to false (map-get? signatures { tx-id: tx-id, signer: signer }))
)

;; Get current transaction nonce
(define-read-only (get-transaction-nonce)
  (var-get transaction-nonce)
)

;; Check if contract is initialized
(define-read-only (is-initialized)
  (var-get initialized)
)

;; Get signature count for a transaction
(define-read-only (get-signature-count (tx-id uint))
  (let
    (
      (agency-signed (has-signed tx-id (var-get agency)))
      (contractor-signed (has-signed tx-id (var-get contractor)))
    )
    (+
      (if agency-signed u1 u0)
      (if contractor-signed u1 u0)
    )
  )
)

;; Private functions

;; Check if caller is agency
(define-private (is-agency)
  (is-eq tx-sender (var-get agency))
)

;; Check if caller is contractor
(define-private (is-contractor)
  (is-eq tx-sender (var-get contractor))
)

;; Check if caller is authorized (agency or contractor)
(define-private (is-authorized)
  (or (is-agency) (is-contractor))
)

;; Public functions

;; Initialize the contract with agency and contractor addresses
;; Can only be called once
(define-public (initialize (agency-address principal) (contractor-address principal))
  (begin
    (asserts! (not (var-get initialized)) ERR-ALREADY-INITIALIZED)
    (asserts! (is-eq tx-sender (var-get agency)) ERR-NOT-AUTHORIZED)
    (var-set agency agency-address)
    (var-set contractor contractor-address)
    (var-set initialized true)
    (ok true)
  )
)

;; Deposit funds into the contract
;; Anyone can deposit, but typically the agency or contractor
(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (ok true)
  )
)

;; Propose a new transaction
;; Only agency or contractor can propose
(define-public (propose-transaction (amount uint) (recipient principal) (description (string-ascii 256)))
  (let
    (
      (tx-id (var-get transaction-nonce))
    )
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (not (is-eq recipient (as-contract tx-sender))) ERR-INVALID-RECIPIENT)
    (asserts! (<= amount (stx-get-balance (as-contract tx-sender))) ERR-INSUFFICIENT-BALANCE)

    ;; Create transaction
    (map-set transactions tx-id {
      amount: amount,
      recipient: recipient,
      executed: false,
      description: description,
      created-at: block-height
    })

    ;; Auto-sign by proposer
    (map-set signatures { tx-id: tx-id, signer: tx-sender } true)

    ;; Increment nonce
    (var-set transaction-nonce (+ tx-id u1))

    (ok tx-id)
  )
)

;; Sign a proposed transaction
;; Only agency or contractor can sign
(define-public (sign-transaction (tx-id uint))
  (let
    (
      (tx (unwrap! (map-get? transactions tx-id) ERR-TRANSACTION-NOT-FOUND))
    )
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed tx)) ERR-ALREADY-EXECUTED)
    (asserts! (not (has-signed tx-id tx-sender)) ERR-ALREADY-SIGNED)

    ;; Add signature
    (map-set signatures { tx-id: tx-id, signer: tx-sender } true)

    (ok true)
  )
)

;; Execute a transaction after getting required signatures
;; Anyone can execute once both parties have signed
(define-public (execute-transaction (tx-id uint))
  (let
    (
      (tx (unwrap! (map-get? transactions tx-id) ERR-TRANSACTION-NOT-FOUND))
      (agency-signed (has-signed tx-id (var-get agency)))
      (contractor-signed (has-signed tx-id (var-get contractor)))
    )
    (asserts! (not (get executed tx)) ERR-ALREADY-EXECUTED)
    (asserts! agency-signed ERR-NOT-ENOUGH-SIGNATURES)
    (asserts! contractor-signed ERR-NOT-ENOUGH-SIGNATURES)

    ;; Mark as executed
    (map-set transactions tx-id (merge tx { executed: true }))

    ;; Transfer funds
    (match (as-contract (stx-transfer? (get amount tx) tx-sender (get recipient tx)))
      success (ok true)
      error ERR-TRANSFER-FAILED
    )
  )
)

;; Revoke signature from a transaction (before execution)
;; Only the signer can revoke their own signature
(define-public (revoke-signature (tx-id uint))
  (let
    (
      (tx (unwrap! (map-get? transactions tx-id) ERR-TRANSACTION-NOT-FOUND))
    )
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed tx)) ERR-ALREADY-EXECUTED)
    (asserts! (has-signed tx-id tx-sender) ERR-NOT-AUTHORIZED)

    ;; Remove signature
    (map-delete signatures { tx-id: tx-id, signer: tx-sender })

    (ok true)
  )
)
