;; title: context-switch-carbon-tax
;; version: 1.0.0
;; summary: Charges mental fees for opening yet another "how to focus" article
;; description: Implements an economic disincentive for excessive context switching through progressive taxation

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-category (err u201))
(define-constant err-invalid-amount (err u202))
(define-constant err-payment-failed (err u203))
(define-constant err-insufficient-balance (err u204))
(define-constant err-transfer-failed (err u205))
(define-constant err-no-rewards (err u206))

;; Base tax rate in microSTX
(define-constant base-tax-rate u100000) ;; 0.1 STX
(define-constant tax-multiplier u2) ;; Doubles with each context switch in same category

;; Reward threshold: users with fewer switches get rewards
(define-constant focus-threshold u5)
(define-constant focus-reward-rate u50000) ;; 0.05 STX per article when focused

;; Categories for tracking
(define-constant category-productivity "productivity")
(define-constant category-learning "learning")
(define-constant category-news "news")
(define-constant category-entertainment "entertainment")
(define-constant category-other "other")

;; data vars
(define-data-var total-articles-opened uint u0)
(define-data-var total-fees-collected uint u0)
(define-data-var total-rewards-paid uint u0)
(define-data-var reward-pool uint u0)
(define-data-var contract-enabled bool true)

;; data maps
(define-map user-category-switches
  { user: principal, category: (string-ascii 32) }
  {
    total-switches: uint,
    switches-today: uint,
    last-switch-block: uint,
    total-fees-paid: uint
  }
)

(define-map user-global-stats
  { user: principal }
  {
    total-articles-opened: uint,
    total-fees-paid: uint,
    total-rewards-earned: uint,
    focus-score: uint,
    last-active-block: uint
  }
)

(define-map category-stats
  { category: (string-ascii 32) }
  {
    total-opens: uint,
    total-fees-collected: uint,
    unique-users: uint
  }
)

(define-map daily-user-activity
  { user: principal, day: uint }
  { article-count: uint }
)

;; private functions
(define-private (calculate-tax (user principal) (category (string-ascii 32)))
  (let (
    (user-switches (default-to 
      { total-switches: u0, switches-today: u0, last-switch-block: u0, total-fees-paid: u0 }
      (map-get? user-category-switches { user: user, category: category })
    ))
    (switches-count (get switches-today user-switches))
  )
    ;; Progressive tax: base-tax * (multiplier ^ switches-today)
    ;; Cap at reasonable level to prevent overflow
    (if (<= switches-count u0)
      base-tax-rate
      (if (is-eq switches-count u1)
        (* base-tax-rate tax-multiplier)
        (if (is-eq switches-count u2)
          (* base-tax-rate (* tax-multiplier tax-multiplier))
          (if (is-eq switches-count u3)
            (* base-tax-rate (* tax-multiplier (* tax-multiplier tax-multiplier)))
            (if (is-eq switches-count u4)
              (* base-tax-rate (* tax-multiplier (* tax-multiplier (* tax-multiplier tax-multiplier))))
              (* base-tax-rate (* tax-multiplier (* tax-multiplier (* tax-multiplier (* tax-multiplier tax-multiplier))))) ;; 5+
            )
          )
        )
      )
    )
  )
)

(define-private (is-new-day (last-block uint))
  ;; Consider new day every 144 blocks (approx 24 hours)
  (>= (- stacks-block-height last-block) u144)
)

(define-private (update-category-stats (category (string-ascii 32)) (fee uint))
  (let (
    (current-stats (default-to 
      { total-opens: u0, total-fees-collected: u0, unique-users: u0 }
      (map-get? category-stats { category: category })
    ))
  )
    (map-set category-stats { category: category }
      {
        total-opens: (+ (get total-opens current-stats) u1),
        total-fees-collected: (+ (get total-fees-collected current-stats) fee),
        unique-users: (get unique-users current-stats)
      }
    )
  )
)

(define-private (update-global-user-stats (user principal) (fee uint))
  (let (
    (current-stats (default-to 
      { total-articles-opened: u0, total-fees-paid: u0, total-rewards-earned: u0, focus-score: u100, last-active-block: u0 }
      (map-get? user-global-stats { user: user })
    ))
  )
    (map-set user-global-stats { user: user }
      {
        total-articles-opened: (+ (get total-articles-opened current-stats) u1),
        total-fees-paid: (+ (get total-fees-paid current-stats) fee),
        total-rewards-earned: (get total-rewards-earned current-stats),
        focus-score: (get focus-score current-stats),
        last-active-block: stacks-block-height
      }
    )
  )
)

;; public functions
(define-public (open-article (category (string-ascii 32)) (payment uint))
  (let (
    (tax-amount (calculate-tax tx-sender category))
    (user-switches (default-to 
      { total-switches: u0, switches-today: u0, last-switch-block: u0, total-fees-paid: u0 }
      (map-get? user-category-switches { user: tx-sender, category: category })
    ))
    (is-new-day-flag (is-new-day (get last-switch-block user-switches)))
    (new-switches-today (if is-new-day-flag u1 (+ (get switches-today user-switches) u1)))
  )
    (asserts! (var-get contract-enabled) (err u207))
    (asserts! (>= payment tax-amount) err-invalid-amount)
    
    ;; Transfer tax to contract
    (try! (stx-transfer? tax-amount tx-sender (as-contract tx-sender)))
    
    ;; Update user category switches
    (map-set user-category-switches { user: tx-sender, category: category }
      {
        total-switches: (+ (get total-switches user-switches) u1),
        switches-today: new-switches-today,
        last-switch-block: stacks-block-height,
        total-fees-paid: (+ (get total-fees-paid user-switches) tax-amount)
      }
    )
    
    ;; Update global stats
    (update-global-user-stats tx-sender tax-amount)
    (update-category-stats category tax-amount)
    
    ;; Update contract vars
    (var-set total-articles-opened (+ (var-get total-articles-opened) u1))
    (var-set total-fees-collected (+ (var-get total-fees-collected) tax-amount))
    (var-set reward-pool (+ (var-get reward-pool) tax-amount))
    
    (ok { tax-paid: tax-amount, switches-today: new-switches-today })
  )
)

(define-public (claim-focus-rewards)
  (let (
    (user-stats (unwrap! (map-get? user-global-stats { user: tx-sender }) err-no-rewards))
    (articles-opened (get total-articles-opened user-stats))
    (reward-amount (* articles-opened focus-reward-rate))
  )
    (asserts! (<= articles-opened focus-threshold) err-no-rewards)
    (asserts! (> reward-amount u0) err-no-rewards)
    (asserts! (<= reward-amount (var-get reward-pool)) err-insufficient-balance)
    
    ;; Transfer reward from contract
    (try! (as-contract (stx-transfer? reward-amount tx-sender (unwrap-panic (some tx-sender)))))
    
    ;; Update stats
    (map-set user-global-stats { user: tx-sender }
      (merge user-stats { total-rewards-earned: (+ (get total-rewards-earned user-stats) reward-amount) })
    )
    
    (var-set reward-pool (- (var-get reward-pool) reward-amount))
    (var-set total-rewards-paid (+ (var-get total-rewards-paid) reward-amount))
    
    (ok reward-amount)
  )
)

(define-public (toggle-contract (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-enabled enabled)
    (ok enabled)
  )
)

;; read only functions
(define-read-only (get-tax-rate (user principal) (category (string-ascii 32)))
  (ok (calculate-tax user category))
)

(define-read-only (get-user-category-stats (user principal) (category (string-ascii 32)))
  (map-get? user-category-switches { user: user, category: category })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-global-stats { user: user })
)

(define-read-only (get-category-stats (category (string-ascii 32)))
  (map-get? category-stats { category: category })
)

(define-read-only (get-contract-stats)
  (ok {
    total-articles-opened: (var-get total-articles-opened),
    total-fees-collected: (var-get total-fees-collected),
    total-rewards-paid: (var-get total-rewards-paid),
    reward-pool: (var-get reward-pool),
    contract-enabled: (var-get contract-enabled)
  })
)

(define-read-only (get-reward-eligibility (user principal))
  (match (map-get? user-global-stats { user: user })
    stats (ok {
      eligible: (<= (get total-articles-opened stats) focus-threshold),
      articles-opened: (get total-articles-opened stats),
      potential-reward: (* (get total-articles-opened stats) focus-reward-rate)
    })
    (ok { eligible: false, articles-opened: u0, potential-reward: u0 })
  )
)

(define-read-only (get-focus-threshold)
  (ok focus-threshold)
)

