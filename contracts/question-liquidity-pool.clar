;; Question Liquidity Pool Contract
;; Matches niche questions with domain mini-experts

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-QUESTION-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-BOUNTY (err u102))
(define-constant ERR-ALREADY-CLAIMED (err u103))
(define-constant ERR-NOT-CLAIMED (err u104))
(define-constant ERR-ALREADY-ANSWERED (err u105))
(define-constant ERR-EXPERT-NOT-REGISTERED (err u106))
(define-constant ERR-INVALID-DOMAIN (err u107))
(define-constant ERR-ALREADY-REGISTERED (err u108))
(define-constant MINIMUM-BOUNTY u1000000) ;; 1 STX in microSTX

;; Data Variables
(define-data-var question-nonce uint u0)
(define-data-var expert-nonce uint u0)

;; Data Maps
(define-map questions
  { question-id: uint }
  {
    asker: principal,
    content: (string-ascii 500),
    domain: (string-ascii 50),
    bounty: uint,
    claimed-by: (optional principal),
    answered: bool,
    answer: (optional (string-ascii 1000)),
    created-at: uint,
    answered-at: (optional uint)
  }
)

(define-map experts
  { expert: principal }
  {
    expert-id: uint,
    domains: (list 10 (string-ascii 50)),
    total-answers: uint,
    total-earnings: uint,
    reputation-score: uint,
    active: bool,
    registered-at: uint
  }
)

(define-map domain-experts
  { domain: (string-ascii 50) }
  { expert-count: uint }
)

(define-map question-claims
  { question-id: uint }
  { claimed-at: uint }
)

;; Read-Only Functions
(define-read-only (get-question (question-id uint))
  (map-get? questions { question-id: question-id })
)

(define-read-only (get-expert (expert principal))
  (map-get? experts { expert: expert })
)

(define-read-only (get-domain-expert-count (domain (string-ascii 50)))
  (default-to 
    { expert-count: u0 }
    (map-get? domain-experts { domain: domain })
  )
)

(define-read-only (get-question-nonce)
  (var-get question-nonce)
)

(define-read-only (get-expert-nonce)
  (var-get expert-nonce)
)

(define-read-only (is-expert-registered (expert principal))
  (is-some (map-get? experts { expert: expert }))
)

(define-read-only (can-claim-question (expert principal) (question-id uint) (domain (string-ascii 50)))
  (let
    (
      (question-data (map-get? questions { question-id: question-id }))
      (expert-data (map-get? experts { expert: expert }))
    )
    (and
      (is-some question-data)
      (is-some expert-data)
      (is-none (get claimed-by (unwrap-panic question-data)))
      (not (get answered (unwrap-panic question-data)))
      (is-eq domain (get domain (unwrap-panic question-data)))
    )
  )
)

;; Public Functions
(define-public (register-as-expert (domains (list 10 (string-ascii 50))))
  (let
    (
      (caller tx-sender)
      (current-expert-id (var-get expert-nonce))
    )
    (asserts! (is-none (map-get? experts { expert: caller })) ERR-ALREADY-REGISTERED)
    (asserts! (> (len domains) u0) ERR-INVALID-DOMAIN)
    
    ;; Register expert
    (map-set experts
      { expert: caller }
      {
        expert-id: current-expert-id,
        domains: domains,
        total-answers: u0,
        total-earnings: u0,
        reputation-score: u100,
        active: true,
        registered-at: stacks-block-height
      }
    )
    
    ;; Update domain expert counts
    (map update-domain-count domains)
    
    ;; Increment expert nonce
    (var-set expert-nonce (+ current-expert-id u1))
    
    (ok current-expert-id)
  )
)

(define-private (update-domain-count (domain (string-ascii 50)))
  (let
    (
      (current-count (get expert-count (get-domain-expert-count domain)))
    )
    (map-set domain-experts
      { domain: domain }
      { expert-count: (+ current-count u1) }
    )
    true
  )
)

(define-public (submit-question (content (string-ascii 500)) (domain (string-ascii 50)) (bounty uint))
  (let
    (
      (caller tx-sender)
      (current-question-id (var-get question-nonce))
    )
    (asserts! (>= bounty MINIMUM-BOUNTY) ERR-INSUFFICIENT-BOUNTY)
    
    ;; Transfer bounty to contract
    (try! (stx-transfer? bounty caller (as-contract tx-sender)))
    
    ;; Create question
    (map-set questions
      { question-id: current-question-id }
      {
        asker: caller,
        content: content,
        domain: domain,
        bounty: bounty,
        claimed-by: none,
        answered: false,
        answer: none,
        created-at: stacks-block-height,
        answered-at: none
      }
    )
    
    ;; Increment question nonce
    (var-set question-nonce (+ current-question-id u1))
    
    (ok current-question-id)
  )
)

(define-public (claim-question (question-id uint))
  (let
    (
      (caller tx-sender)
      (question-data (unwrap! (map-get? questions { question-id: question-id }) ERR-QUESTION-NOT-FOUND))
      (expert-data (unwrap! (map-get? experts { expert: caller }) ERR-EXPERT-NOT-REGISTERED))
    )
    (asserts! (is-none (get claimed-by question-data)) ERR-ALREADY-CLAIMED)
    (asserts! (not (get answered question-data)) ERR-ALREADY-ANSWERED)
    (asserts! (get active expert-data) ERR-NOT-AUTHORIZED)
    
    ;; Update question with claim
    (map-set questions
      { question-id: question-id }
      (merge question-data { claimed-by: (some caller) })
    )
    
    ;; Record claim timestamp
    (map-set question-claims
      { question-id: question-id }
      { claimed-at: stacks-block-height }
    )
    
    (ok true)
  )
)

(define-public (submit-answer (question-id uint) (answer (string-ascii 1000)))
  (let
    (
      (caller tx-sender)
      (question-data (unwrap! (map-get? questions { question-id: question-id }) ERR-QUESTION-NOT-FOUND))
      (expert-data (unwrap! (map-get? experts { expert: caller }) ERR-EXPERT-NOT-REGISTERED))
    )
    (asserts! (is-some (get claimed-by question-data)) ERR-NOT-CLAIMED)
    (asserts! (is-eq (some caller) (get claimed-by question-data)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get answered question-data)) ERR-ALREADY-ANSWERED)
    
    ;; Update question with answer
    (map-set questions
      { question-id: question-id }
      (merge question-data 
        {
          answered: true,
          answer: (some answer),
          answered-at: (some stacks-block-height)
        }
      )
    )
    
    ;; Transfer bounty to expert
    (try! (as-contract (stx-transfer? (get bounty question-data) tx-sender caller)))
    
    ;; Update expert stats
    (map-set experts
      { expert: caller }
      (merge expert-data
        {
          total-answers: (+ (get total-answers expert-data) u1),
          total-earnings: (+ (get total-earnings expert-data) (get bounty question-data)),
          reputation-score: (+ (get reputation-score expert-data) u10)
        }
      )
    )
    
    (ok true)
  )
)

(define-public (update-expert-status (active bool))
  (let
    (
      (caller tx-sender)
      (expert-data (unwrap! (map-get? experts { expert: caller }) ERR-EXPERT-NOT-REGISTERED))
    )
    (map-set experts
      { expert: caller }
      (merge expert-data { active: active })
    )
    (ok true)
  )
)

;; Initialize contract
(begin
  (var-set question-nonce u0)
  (var-set expert-nonce u0)
)

;; title: question-liquidity-pool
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

