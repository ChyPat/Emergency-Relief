;; emergency-relief-fund.clar - Secure emergency relief fund distribution system
;; Enhanced with access control, fund validation, and audit trails

;; Error codes
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_STATE (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_INVALID_INPUT (err u104))
(define-constant ERR_DUPLICATE_ENTRY (err u105))
(define-constant ERR_AMOUNT_EXCEEDS_LIMIT (err u106))

;; Constants
(define-constant PARTNER_TYPES {relief-org: u1, field-coordinator: u2, auditor: u3})
(define-constant FUND_STATUS {active: u1, paused: u2, closed: u3})
(define-constant MAX_DISTRIBUTION_AMOUNT u1000000000) ;; 1 billion STX max per transaction
(define-constant ZERO_ADDRESS 'SP000000000000000000002Q6VF78)

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var fund-counter uint u0)
(define-data-var total-distributed uint u0)
(define-data-var paused bool false)

;; Data maps
(define-map partners principal {
  partner-type: uint,
  verified: bool,
  name: (string-utf8 50),
  created-at: uint
})

(define-map relief-funds uint {
  name: (string-utf8 50),
  coordinator: principal,
  target-amount: uint,
  collected-amount: uint,
  distributed-amount: uint,
  status: uint,
  region: (string-utf8 50),
  created-at: uint,
  updated-at: uint
})

(define-map beneficiary-records {fund-id: uint, beneficiary-ref: (string-utf8 30)} {
  name: (string-utf8 50),
  allocated-amount: uint,
  received-amount: uint,
  verified: bool,
  created-at: uint
})

(define-map distribution-audit {fund-id: uint, tx-id: uint} {
  distributor: principal,
  beneficiary-ref: (string-utf8 30),
  amount: uint,
  timestamp: uint
})

(define-data-var audit-counter uint u0)

;; Read-only functions
(define-read-only (get-partner (partner principal))
  (map-get? partners partner))

(define-read-only (get-relief-fund (fund-id uint))
  (map-get? relief-funds fund-id))

(define-read-only (get-beneficiary-record (fund-id uint) (beneficiary-ref (string-utf8 30)))
  (map-get? beneficiary-records {fund-id: fund-id, beneficiary-ref: beneficiary-ref}))

(define-read-only (get-total-distributed)
  (var-get total-distributed))

(define-read-only (is-contract-paused)
  (var-get paused))

;; Helper functions
(define-private (is-owner)
  (is-eq tx-sender (var-get contract-owner)))

(define-private (is-verified-coordinator)
  (match (get-partner tx-sender)
    partner (and (is-eq (get partner-type partner) (get field-coordinator PARTNER_TYPES))
                 (get verified partner))
    false))

(define-private (validate-string-50 (input (string-utf8 50)))
  (and (> (len input) u0) (<= (len input) u50)))

(define-private (validate-string-30 (input (string-utf8 30)))
  (and (> (len input) u0) (<= (len input) u30)))

(define-private (validate-principal-address (input principal))
  (not (is-eq input ZERO_ADDRESS)))

(define-private (validate-amount (amount uint))
  (and (> amount u0) (<= amount MAX_DISTRIBUTION_AMOUNT)))

;; Public functions
(define-public (register-partner (partner-type uint) (name (string-utf8 50)))
  (begin
    (asserts! (not (var-get paused)) ERR_INVALID_STATE)
    (asserts! (and (>= partner-type (get relief-org PARTNER_TYPES))
                   (<= partner-type (get auditor PARTNER_TYPES)))
              ERR_UNAUTHORIZED)
    (asserts! (validate-string-50 name) ERR_INVALID_INPUT)
    (asserts! (is-none (get-partner tx-sender)) ERR_DUPLICATE_ENTRY)
    (map-set partners tx-sender {
      partner-type: partner-type,
      verified: false,
      name: name,
      created-at: stacks-block-height
    })
    (ok true)))

(define-public (create-relief-fund (name (string-utf8 50)) (target-amount uint) (region (string-utf8 50)))
  (begin
    (asserts! (not (var-get paused)) ERR_INVALID_STATE)
    (asserts! (is-verified-coordinator) ERR_UNAUTHORIZED)
    (asserts! (validate-string-50 name) ERR_INVALID_INPUT)
    (asserts! (validate-amount target-amount) ERR_INVALID_INPUT)
    (asserts! (validate-string-50 region) ERR_INVALID_INPUT)
    (let ((fund-id (+ (var-get fund-counter) u1)))
      (var-set fund-counter fund-id)
      (map-set relief-funds fund-id {
        name: name,
        coordinator: tx-sender,
        target-amount: target-amount,
        collected-amount: u0,
        distributed-amount: u0,
        status: (get active FUND_STATUS),
        region: region,
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      })
      (ok fund-id))))

(define-public (contribute-to-fund (fund-id uint) (amount uint))
  (let ((fund (unwrap! (get-relief-fund fund-id) ERR_NOT_FOUND)))
    (asserts! (not (var-get paused)) ERR_INVALID_STATE)
    (asserts! (is-eq (get status fund) (get active FUND_STATUS)) ERR_INVALID_STATE)
    (asserts! (validate-amount amount) ERR_INVALID_INPUT)
    (asserts! (<= (+ (get collected-amount fund) amount) (get target-amount fund)) ERR_AMOUNT_EXCEEDS_LIMIT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set relief-funds fund-id (merge fund {
      collected-amount: (+ (get collected-amount fund) amount),
      updated-at: stacks-block-height
    }))
    (ok true)))

(define-public (register-beneficiary 
                (fund-id uint)
                (beneficiary-ref (string-utf8 30))
                (name (string-utf8 50))
                (allocated-amount uint))
  (let ((fund (unwrap! (get-relief-fund fund-id) ERR_NOT_FOUND)))
    (asserts! (not (var-get paused)) ERR_INVALID_STATE)
    (asserts! (is-eq tx-sender (get coordinator fund)) ERR_UNAUTHORIZED)
    (asserts! (validate-string-30 beneficiary-ref) ERR_INVALID_INPUT)
    (asserts! (validate-string-50 name) ERR_INVALID_INPUT)
    (asserts! (validate-amount allocated-amount) ERR_INVALID_INPUT)
    (asserts! (<= (+ (get distributed-amount fund) allocated-amount) (get collected-amount fund)) ERR_INSUFFICIENT_FUNDS)
    (asserts! (is-none (get-beneficiary-record fund-id beneficiary-ref)) ERR_DUPLICATE_ENTRY)
    (map-set beneficiary-records {fund-id: fund-id, beneficiary-ref: beneficiary-ref} {
      name: name,
      allocated-amount: allocated-amount,
      received-amount: u0,
      verified: false,
      created-at: stacks-block-height
    })
    (ok true)))

(define-public (distribute-relief 
                (fund-id uint)
                (beneficiary-ref (string-utf8 30))
                (amount uint))
  (let ((fund (unwrap! (get-relief-fund fund-id) ERR_NOT_FOUND))
        (beneficiary (unwrap! (get-beneficiary-record fund-id beneficiary-ref) ERR_NOT_FOUND)))
    (asserts! (not (var-get paused)) ERR_INVALID_STATE)
    (asserts! (is-eq tx-sender (get coordinator fund)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status fund) (get active FUND_STATUS)) ERR_INVALID_STATE)
    (asserts! (validate-amount amount) ERR_INVALID_INPUT)
    (asserts! (<= amount (- (get allocated-amount beneficiary) (get received-amount beneficiary))) ERR_INSUFFICIENT_FUNDS)
    
    ;; Update beneficiary record
    (map-set beneficiary-records {fund-id: fund-id, beneficiary-ref: beneficiary-ref}
      (merge beneficiary {received-amount: (+ (get received-amount beneficiary) amount)}))
    
    ;; Update fund record
    (map-set relief-funds fund-id
      (merge fund {
        distributed-amount: (+ (get distributed-amount fund) amount),
        updated-at: stacks-block-height
      }))
    
    ;; Log audit trail
    (let ((audit-id (+ (var-get audit-counter) u1)))
      (var-set audit-counter audit-id)
      (map-set distribution-audit {fund-id: fund-id, tx-id: audit-id} {
        distributor: tx-sender,
        beneficiary-ref: beneficiary-ref,
        amount: amount,
        timestamp: stacks-block-height
      })
      (var-set total-distributed (+ (var-get total-distributed) amount))
      (ok true))))

(define-public (close-relief-fund (fund-id uint))
  (let ((fund (unwrap! (get-relief-fund fund-id) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (get coordinator fund)) ERR_UNAUTHORIZED)
    (map-set relief-funds fund-id
      (merge fund {
        status: (get closed FUND_STATUS),
        updated-at: stacks-block-height
      }))
    (ok true)))

;; Admin functions
(define-public (verify-partner (partner principal))
  (begin
    (asserts! (is-owner) ERR_UNAUTHORIZED)
    (asserts! (validate-principal-address partner) ERR_INVALID_INPUT)
    (let ((partner-data (unwrap! (get-partner partner) ERR_NOT_FOUND)))
      (map-set partners partner (merge partner-data {verified: true}))
      (ok true))))

(define-public (pause-contract)
  (begin
    (asserts! (is-owner) ERR_UNAUTHORIZED)
    (var-set paused true)
    (ok true)))

(define-public (resume-contract)
  (begin
    (asserts! (is-owner) ERR_UNAUTHORIZED)
    (var-set paused false)
    (ok true)))

(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-owner) ERR_UNAUTHORIZED)
    (asserts! (validate-principal-address new-owner) ERR_INVALID_INPUT)
    (var-set contract-owner new-owner)
    (ok true)))
