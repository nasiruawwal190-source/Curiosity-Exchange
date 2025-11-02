;; Explanation Bonding Curve Contract
;; Prices clarity by rarity and demand

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-PRICE (err u201))
(define-constant ERR-EXPERT-NOT-FOUND (err u202))
(define-constant ERR-DOMAIN-NOT-FOUND (err u203))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u204))
(define-constant ERR-INVALID-RATING (err u205))
(define-constant ERR-EXPLANATION-NOT-FOUND (err u206))
(define-constant BASE-PRICE u500000) ;; 0.5 STX in microSTX
(define-constant PRICE-MULTIPLIER u100)
(define-constant MAX-RATING u5)
(define-constant REPUTATION-BOOST u50)

;; Data Variables
(define-data-var explanation-nonce uint u0)
(define-data-var total-explanations uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; Data Maps
(define-map expert-pricing
  { expert: principal }
  {
    base-rate: uint,
    demand-multiplier: uint,
    rarity-score: uint,
    total-requests: uint,
    average-rating: uint,
    price-tier: uint,
    last-updated: uint
  }
)

(define-map domain-pricing
  { domain: (string-ascii 50) }
  {
    base-domain-rate: uint,
    expert-count: uint,
    total-requests: uint,
    average-completion-time: uint,
    demand-factor: uint
  }
)

(define-map explanations
  { explanation-id: uint }
  {
    expert: principal,
    requester: principal,
    domain: (string-ascii 50),
    price-paid: uint,
    rating: (optional uint),
    content: (string-ascii 1000),
    created-at: uint,
    completed: bool
  }
)

(define-map expert-performance
  { expert: principal, period: uint }
  {
    explanations-given: uint,
    total-earnings: uint,
    average-rating: uint
  }
)

;; Read-Only Functions
(define-read-only (get-expert-pricing (expert principal))
  (map-get? expert-pricing { expert: expert })
)

(define-read-only (get-domain-pricing (domain (string-ascii 50)))
  (map-get? domain-pricing { domain: domain })
)

(define-read-only (get-explanation (explanation-id uint))
  (map-get? explanations { explanation-id: explanation-id })
)

(define-read-only (get-explanation-nonce)
  (var-get explanation-nonce)
)

(define-read-only (get-total-explanations)
  (var-get total-explanations)
)

(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

(define-read-only (calculate-explanation-price (expert principal) (domain (string-ascii 50)))
  (let
    (
      (expert-data (default-to
        {
          base-rate: BASE-PRICE,
          demand-multiplier: u100,
          rarity-score: u100,
          total-requests: u0,
          average-rating: u0,
          price-tier: u1,
          last-updated: u0
        }
        (map-get? expert-pricing { expert: expert })
      ))
      (domain-data (default-to
        {
          base-domain-rate: BASE-PRICE,
          expert-count: u1,
          total-requests: u0,
          average-completion-time: u0,
          demand-factor: u100
        }
        (map-get? domain-pricing { domain: domain })
      ))
      (base (get base-rate expert-data))
      (demand-mult (get demand-multiplier expert-data))
      (rarity (get rarity-score expert-data))
      (domain-demand (get demand-factor domain-data))
    )
    (ok (/
      (* (* (* base demand-mult) rarity) domain-demand)
      u1000000
    ))
  )
)

(define-read-only (get-expert-rarity-score (expert principal) (domain (string-ascii 50)))
  (let
    (
      (domain-data (map-get? domain-pricing { domain: domain }))
    )
    (if (is-some domain-data)
      (let
        (
          (expert-count (get expert-count (unwrap-panic domain-data)))
        )
        (if (<= expert-count u5)
          u300  ;; Very rare
          (if (<= expert-count u20)
            u200  ;; Rare
            (if (<= expert-count u50)
              u150  ;; Uncommon
              u100  ;; Common
            )
          )
        )
      )
      u100  ;; Default rarity
    )
  )
)

;; Public Functions
(define-public (initialize-expert-pricing (expert principal) (domain (string-ascii 50)))
  (let
    (
      (rarity (get-expert-rarity-score expert domain))
    )
    (map-set expert-pricing
      { expert: expert }
      {
        base-rate: BASE-PRICE,
        demand-multiplier: u100,
        rarity-score: rarity,
        total-requests: u0,
        average-rating: u0,
        price-tier: u1,
        last-updated: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (initialize-domain-pricing (domain (string-ascii 50)) (expert-count uint))
  (begin
    (map-set domain-pricing
      { domain: domain }
      {
        base-domain-rate: BASE-PRICE,
        expert-count: expert-count,
        total-requests: u0,
        average-completion-time: u0,
        demand-factor: u100
      }
    )
    (ok true)
  )
)

(define-public (request-explanation (expert principal) (domain (string-ascii 50)) (payment uint))
  (let
    (
      (caller tx-sender)
      (current-id (var-get explanation-nonce))
      (calculated-price (unwrap! (calculate-explanation-price expert domain) ERR-INVALID-PRICE))
    )
    (asserts! (>= payment calculated-price) ERR-INSUFFICIENT-PAYMENT)
    
    ;; Transfer payment to contract
    (try! (stx-transfer? payment caller (as-contract tx-sender)))
    
    ;; Create explanation record
    (map-set explanations
      { explanation-id: current-id }
      {
        expert: expert,
        requester: caller,
        domain: domain,
        price-paid: payment,
        rating: none,
        content: "",
        created-at: stacks-block-height,
        completed: false
      }
    )
    
    ;; Update expert pricing demand
    (try! (update-expert-demand expert))
    
    ;; Update domain demand
    (try! (update-domain-demand domain))
    
    ;; Increment nonces
    (var-set explanation-nonce (+ current-id u1))
    (var-set total-explanations (+ (var-get total-explanations) u1))
    
    (ok current-id)
  )
)

(define-public (complete-explanation (explanation-id uint) (content (string-ascii 1000)))
  (let
    (
      (caller tx-sender)
      (explanation-data (unwrap! (map-get? explanations { explanation-id: explanation-id }) ERR-EXPLANATION-NOT-FOUND))
      (platform-fee (/ (* (get price-paid explanation-data) (var-get platform-fee-percentage)) u100))
      (expert-payment (- (get price-paid explanation-data) platform-fee))
    )
    (asserts! (is-eq caller (get expert explanation-data)) ERR-NOT-AUTHORIZED)
    (asserts! (not (get completed explanation-data)) ERR-NOT-AUTHORIZED)
    
    ;; Update explanation
    (map-set explanations
      { explanation-id: explanation-id }
      (merge explanation-data
        {
          content: content,
          completed: true
        }
      )
    )
    
    ;; Transfer payment to expert (minus platform fee)
    (try! (as-contract (stx-transfer? expert-payment tx-sender caller)))
    
    (ok true)
  )
)

(define-public (rate-explanation (explanation-id uint) (rating uint))
  (let
    (
      (caller tx-sender)
      (explanation-data (unwrap! (map-get? explanations { explanation-id: explanation-id }) ERR-EXPLANATION-NOT-FOUND))
      (expert (get expert explanation-data))
    )
    (asserts! (is-eq caller (get requester explanation-data)) ERR-NOT-AUTHORIZED)
    (asserts! (get completed explanation-data) ERR-NOT-AUTHORIZED)
    (asserts! (<= rating MAX-RATING) ERR-INVALID-RATING)
    (asserts! (>= rating u1) ERR-INVALID-RATING)
    
    ;; Update explanation with rating
    (map-set explanations
      { explanation-id: explanation-id }
      (merge explanation-data { rating: (some rating) })
    )
    
    ;; Update expert pricing based on rating
    (try! (update-expert-rating expert rating))
    
    (ok true)
  )
)

;; Private Functions
(define-private (update-expert-demand (expert principal))
  (let
    (
      (expert-data (unwrap! (map-get? expert-pricing { expert: expert }) ERR-EXPERT-NOT-FOUND))
      (new-requests (+ (get total-requests expert-data) u1))
      (new-multiplier (+ (get demand-multiplier expert-data) u5))
    )
    (map-set expert-pricing
      { expert: expert }
      (merge expert-data
        {
          total-requests: new-requests,
          demand-multiplier: new-multiplier,
          last-updated: stacks-block-height
        }
      )
    )
    (ok true)
  )
)

(define-private (update-domain-demand (domain (string-ascii 50)))
  (let
    (
      (domain-data (unwrap! (map-get? domain-pricing { domain: domain }) ERR-DOMAIN-NOT-FOUND))
      (new-requests (+ (get total-requests domain-data) u1))
      (new-demand (+ (get demand-factor domain-data) u2))
    )
    (map-set domain-pricing
      { domain: domain }
      (merge domain-data
        {
          total-requests: new-requests,
          demand-factor: new-demand
        }
      )
    )
    (ok true)
  )
)

(define-private (update-expert-rating (expert principal) (rating uint))
  (let
    (
      (expert-data (unwrap! (map-get? expert-pricing { expert: expert }) ERR-EXPERT-NOT-FOUND))
      (current-avg (get average-rating expert-data))
      (total-requests (get total-requests expert-data))
      (new-avg (/ (+ (* current-avg (- total-requests u1)) rating) total-requests))
    )
    (map-set expert-pricing
      { expert: expert }
      (merge expert-data { average-rating: new-avg })
    )
    (ok true)
  )
)

(define-public (adjust-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-fee u10) ERR-INVALID-PRICE)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; Initialize contract
(begin
  (var-set explanation-nonce u0)
  (var-set total-explanations u0)
  (var-set platform-fee-percentage u5)
)

;; title: explanation-bonding-curve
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

