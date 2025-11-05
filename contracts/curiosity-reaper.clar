;; title: curiosity-reaper
;; version: 1.0.0
;; summary: Harvests tabs after 14 days of "I'll read this later"
;; description: Manages the lifecycle of deferred content by tracking tabs and enforcing time-based culling policies

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-expired (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-transfer-failed (err u106))

;; Grace period: 14 days in blocks (approximately 2016 blocks at 10 min/block)
(define-constant grace-period-blocks u2016)

;; Reward amounts in microSTX
(define-constant voluntary-cleanup-reward u1000000) ;; 1 STX
(define-constant reaping-reward u500000) ;; 0.5 STX

;; data vars
(define-data-var next-tab-id uint u0)
(define-data-var total-tabs-reaped uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var contract-enabled bool true)

;; data maps
(define-map tabs
  { tab-id: uint }
  {
    owner: principal,
    url: (string-ascii 256),
    title: (string-ascii 128),
    registered-at: uint,
    expires-at: uint,
    is-active: bool
  }
)

(define-map user-tabs
  { user: principal, tab-id: uint }
  { exists: bool }
)

(define-map user-stats
  { user: principal }
  {
    total-tabs-registered: uint,
    total-tabs-reaped: uint,
    total-voluntary-cleanups: uint,
    total-rewards-earned: uint
  }
)

;; private functions
(define-private (get-next-tab-id)
  (let ((current-id (var-get next-tab-id)))
    (var-set next-tab-id (+ current-id u1))
    current-id
  )
)

(define-private (update-user-stats (user principal) (tabs-registered uint) (tabs-reaped uint) (voluntary-cleanups uint) (rewards uint))
  (let (
    (current-stats (default-to 
      { total-tabs-registered: u0, total-tabs-reaped: u0, total-voluntary-cleanups: u0, total-rewards-earned: u0 }
      (map-get? user-stats { user: user })
    ))
  )
    (map-set user-stats { user: user }
      {
        total-tabs-registered: (+ (get total-tabs-registered current-stats) tabs-registered),
        total-tabs-reaped: (+ (get total-tabs-reaped current-stats) tabs-reaped),
        total-voluntary-cleanups: (+ (get total-voluntary-cleanups current-stats) voluntary-cleanups),
        total-rewards-earned: (+ (get total-rewards-earned current-stats) rewards)
      }
    )
  )
)

(define-private (transfer-reward (recipient principal) (amount uint))
  (as-contract (stx-transfer? amount tx-sender recipient))
)

;; public functions
(define-public (register-tab (url (string-ascii 256)) (title (string-ascii 128)))
  (let (
    (tab-id (get-next-tab-id))
    (current-block stacks-block-height)
    (expires-at (+ current-block grace-period-blocks))
  )
    (asserts! (var-get contract-enabled) (err u107))
    (asserts! (> (len url) u0) (err u108))
    (asserts! (> (len title) u0) (err u109))
    
    (map-set tabs { tab-id: tab-id }
      {
        owner: tx-sender,
        url: url,
        title: title,
        registered-at: current-block,
        expires-at: expires-at,
        is-active: true
      }
    )
    
    (map-set user-tabs { user: tx-sender, tab-id: tab-id } { exists: true })
    (update-user-stats tx-sender u1 u0 u0 u0)
    
    (ok tab-id)
  )
)

(define-public (reap-tab (tab-id uint))
  (let (
    (tab-data (unwrap! (map-get? tabs { tab-id: tab-id }) err-not-found))
    (is-expired (>= stacks-block-height (get expires-at tab-data)))
  )
    (asserts! (get is-active tab-data) err-not-found)
    (asserts! (is-eq tx-sender (get owner tab-data)) err-unauthorized)
    (asserts! is-expired err-not-expired)
    
    (map-set tabs { tab-id: tab-id }
      (merge tab-data { is-active: false })
    )
    
    (var-set total-tabs-reaped (+ (var-get total-tabs-reaped) u1))
    (update-user-stats tx-sender u0 u1 u0 reaping-reward)
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reaping-reward))
    
    (try! (transfer-reward tx-sender reaping-reward))
    
    (ok reaping-reward)
  )
)

(define-public (voluntary-cleanup (tab-id uint))
  (let (
    (tab-data (unwrap! (map-get? tabs { tab-id: tab-id }) err-not-found))
  )
    (asserts! (get is-active tab-data) err-not-found)
    (asserts! (is-eq tx-sender (get owner tab-data)) err-unauthorized)
    
    (map-set tabs { tab-id: tab-id }
      (merge tab-data { is-active: false })
    )
    
    (var-set total-tabs-reaped (+ (var-get total-tabs-reaped) u1))
    (update-user-stats tx-sender u0 u1 u1 voluntary-cleanup-reward)
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) voluntary-cleanup-reward))
    
    (try! (transfer-reward tx-sender voluntary-cleanup-reward))
    
    (ok voluntary-cleanup-reward)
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
(define-read-only (get-tab-info (tab-id uint))
  (map-get? tabs { tab-id: tab-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (get-contract-stats)
  (ok {
    total-tabs-registered: (var-get next-tab-id),
    total-tabs-reaped: (var-get total-tabs-reaped),
    total-rewards-distributed: (var-get total-rewards-distributed),
    contract-enabled: (var-get contract-enabled)
  })
)

(define-read-only (is-tab-expired (tab-id uint))
  (match (map-get? tabs { tab-id: tab-id })
    tab-data (ok (>= stacks-block-height (get expires-at tab-data)))
    err-not-found
  )
)

(define-read-only (get-grace-period)
  (ok grace-period-blocks)
)

(define-read-only (get-rewards-info)
  (ok {
    voluntary-cleanup-reward: voluntary-cleanup-reward,
    reaping-reward: reaping-reward
  })
)

