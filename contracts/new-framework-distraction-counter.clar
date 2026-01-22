;; title: new-framework-distraction-counter
;; version: 1.0.0
;; summary: Tracks project abandonment correlation with HackerNews trends
;; description: Monitors when developers abandon projects in favor of shiny new
;;              frameworks and technologies, correlating abandonment events with
;;              trending topics to identify distraction patterns.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_NOT_FOUND (err u201))
(define-constant ERR_INVALID_INPUT (err u202))
(define-constant ERR_ALREADY_EXISTS (err u203))
(define-constant ERR_TREND_EXPIRED (err u204))
(define-constant MAX_FRAMEWORK_NAME_LENGTH u50)
(define-constant MAX_TREND_SCORE u1000)
(define-constant TREND_DECAY_FACTOR u95)
(define-constant HIGH_CORRELATION_THRESHOLD u70)
(define-constant ABANDONMENT_WINDOW u4320) ;; ~30 days in blocks

;; Data Variables
(define-data-var total-abandonments uint u0)
(define-data-var total-frameworks uint u0)
(define-data-var total-correlations uint u0)
(define-data-var highest-distraction-score uint u0)

;; Data Maps
(define-map frameworks
  { framework-id: uint }
  {
    name: (string-ascii 50),
    trend-score: uint,
    first-seen: uint,
    peak-popularity: uint,
    total-mentions: uint,
    caused-abandonments: uint,
    last-updated: uint,
    is-trending: bool
  }
)

(define-map abandonment-events
  { event-id: uint }
  {
    user: principal,
    old-project: (string-ascii 50),
    new-framework: (string-ascii 50),
    framework-id: uint,
    abandonment-block: uint,
    distraction-score: uint,
    correlation-strength: uint,
    reason: (string-ascii 100)
  }
)

(define-map user-abandonment-history
  { user: principal }
  {
    total-abandonments: uint,
    frameworks-tried: (list 50 uint),
    avg-project-lifespan: uint,
    distraction-level: uint
  }
)

(define-map framework-correlations
  { framework-id: uint }
  {
    concurrent-abandonments: uint,
    correlation-percentage: uint,
    peak-distraction-period: uint,
    affected-users: (list 100 principal)
  }
)

(define-map trend-timeline
  { block-range: uint }
  {
    trending-frameworks: (list 20 uint),
    abandonment-count: uint,
    avg-correlation: uint
  }
)

;; Private Functions

(define-private (calculate-distraction-score (trend-score uint) (time-diff uint))
  (if (is-eq time-diff u0)
    trend-score
    (let (
      (recency-factor (if (<= time-diff ABANDONMENT_WINDOW) u100 u50))
      (weighted-score (/ (* trend-score recency-factor) u100))
    )
      (if (> weighted-score MAX_TREND_SCORE) MAX_TREND_SCORE weighted-score)
    )
  )
)

(define-private (calculate-correlation-strength (abandonments uint) (trend-score uint))
  (if (is-eq trend-score u0)
    u0
    (let (
      (base-correlation (/ (* abandonments u100) (+ trend-score u1)))
    )
      (if (> base-correlation u100) u100 base-correlation)
    )
  )
)

(define-private (is-high-correlation (correlation uint))
  (>= correlation HIGH_CORRELATION_THRESHOLD)
)

(define-private (update-trend-score (current-score uint) (mentions uint))
  (let (
    (decayed-score (/ (* current-score TREND_DECAY_FACTOR) u100))
    (new-score (+ decayed-score mentions))
  )
    (if (> new-score MAX_TREND_SCORE) MAX_TREND_SCORE new-score)
  )
)

(define-private (add-framework-to-user (user principal) (framework-id uint))
  (let (
    (history (default-to 
      { total-abandonments: u0, frameworks-tried: (list), avg-project-lifespan: u0, distraction-level: u0 }
      (map-get? user-abandonment-history { user: user })
    ))
    (current-frameworks (get frameworks-tried history))
    (updated-frameworks (unwrap! (as-max-len? (append current-frameworks framework-id) u50) false))
  )
    (map-set user-abandonment-history
      { user: user }
      (merge history { frameworks-tried: updated-frameworks })
    )
    true
  )
)

(define-private (add-affected-user (framework-id uint) (user principal))
  (let (
    (correlation (default-to
      { concurrent-abandonments: u0, correlation-percentage: u0, peak-distraction-period: u0, affected-users: (list) }
      (map-get? framework-correlations { framework-id: framework-id })
    ))
    (current-users (get affected-users correlation))
    (updated-users (unwrap! (as-max-len? (append current-users user) u100) false))
  )
    (map-set framework-correlations
      { framework-id: framework-id }
      (merge correlation { affected-users: updated-users })
    )
    true
  )
)

;; Public Functions

(define-public (register-framework (name (string-ascii 50)) (initial-trend-score uint))
  (let (
    (framework-id (+ (var-get total-frameworks) u1))
  )
    (asserts! (<= initial-trend-score MAX_TREND_SCORE) ERR_INVALID_INPUT)
    
    (map-set frameworks
      { framework-id: framework-id }
      {
        name: name,
        trend-score: initial-trend-score,
        first-seen: stacks-block-height,
        peak-popularity: initial-trend-score,
        total-mentions: u1,
        caused-abandonments: u0,
        last-updated: stacks-block-height,
        is-trending: (> initial-trend-score u50)
      }
    )
    
    (map-set framework-correlations
      { framework-id: framework-id }
      {
        concurrent-abandonments: u0,
        correlation-percentage: u0,
        peak-distraction-period: stacks-block-height,
        affected-users: (list)
      }
    )
    
    (var-set total-frameworks framework-id)
    (ok framework-id)
  )
)

(define-public (record-abandonment
  (old-project (string-ascii 50))
  (new-framework (string-ascii 50))
  (framework-id uint)
  (reason (string-ascii 100))
)
  (let (
    (event-id (+ (var-get total-abandonments) u1))
    (framework (unwrap! (map-get? frameworks { framework-id: framework-id }) ERR_NOT_FOUND))
    (time-diff (- stacks-block-height (get last-updated framework)))
    (distraction (calculate-distraction-score (get trend-score framework) time-diff))
    (correlation (calculate-correlation-strength (get caused-abandonments framework) (get trend-score framework)))
  )
    (map-set abandonment-events
      { event-id: event-id }
      {
        user: tx-sender,
        old-project: old-project,
        new-framework: new-framework,
        framework-id: framework-id,
        abandonment-block: stacks-block-height,
        distraction-score: distraction,
        correlation-strength: correlation,
        reason: reason
      }
    )
    
    (map-set frameworks
      { framework-id: framework-id }
      (merge framework {
        caused-abandonments: (+ (get caused-abandonments framework) u1),
        last-updated: stacks-block-height
      })
    )
    
    (let (
      (correlation-data (unwrap! (map-get? framework-correlations { framework-id: framework-id }) ERR_NOT_FOUND))
      (new-concurrent (+ (get concurrent-abandonments correlation-data) u1))
      (new-correlation-pct (calculate-correlation-strength new-concurrent (get trend-score framework)))
    )
      (map-set framework-correlations
        { framework-id: framework-id }
        (merge correlation-data {
          concurrent-abandonments: new-concurrent,
          correlation-percentage: new-correlation-pct,
          peak-distraction-period: (if (is-high-correlation new-correlation-pct) stacks-block-height (get peak-distraction-period correlation-data))
        })
      )
    )
    
    (let (
      (user-history (default-to
        { total-abandonments: u0, frameworks-tried: (list), avg-project-lifespan: u0, distraction-level: u0 }
        (map-get? user-abandonment-history { user: tx-sender })
      ))
      (new-total (+ (get total-abandonments user-history) u1))
      (new-distraction (/ (+ (* (get distraction-level user-history) (get total-abandonments user-history)) distraction) new-total))
    )
      (map-set user-abandonment-history
        { user: tx-sender }
        (merge user-history {
          total-abandonments: new-total,
          distraction-level: new-distraction
        })
      )
    )
    
    (add-framework-to-user tx-sender framework-id)
    (add-affected-user framework-id tx-sender)
    (var-set total-abandonments event-id)
    (var-set total-correlations (+ (var-get total-correlations) u1))
    
    (if (> distraction (var-get highest-distraction-score))
      (var-set highest-distraction-score distraction)
      true
    )
    
    (ok event-id)
  )
)

(define-public (update-framework-trend (framework-id uint) (new-mentions uint))
  (let (
    (framework (unwrap! (map-get? frameworks { framework-id: framework-id }) ERR_NOT_FOUND))
    (updated-score (update-trend-score (get trend-score framework) new-mentions))
    (new-peak (if (> updated-score (get peak-popularity framework)) updated-score (get peak-popularity framework)))
  )
    (map-set frameworks
      { framework-id: framework-id }
      (merge framework {
        trend-score: updated-score,
        peak-popularity: new-peak,
        total-mentions: (+ (get total-mentions framework) new-mentions),
        last-updated: stacks-block-height,
        is-trending: (> updated-score u50)
      })
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-framework (framework-id uint))
  (ok (map-get? frameworks { framework-id: framework-id }))
)

(define-read-only (get-abandonment-event (event-id uint))
  (ok (map-get? abandonment-events { event-id: event-id }))
)

(define-read-only (get-user-history (user principal))
  (ok (map-get? user-abandonment-history { user: user }))
)

(define-read-only (get-framework-correlation (framework-id uint))
  (ok (map-get? framework-correlations { framework-id: framework-id }))
)

(define-read-only (get-total-abandonments)
  (ok (var-get total-abandonments))
)

(define-read-only (get-total-frameworks)
  (ok (var-get total-frameworks))
)

(define-read-only (get-highest-distraction-score)
  (ok (var-get highest-distraction-score))
)

(define-read-only (get-correlation-stats (framework-id uint))
  (let (
    (framework (unwrap! (map-get? frameworks { framework-id: framework-id }) ERR_NOT_FOUND))
    (correlation (unwrap! (map-get? framework-correlations { framework-id: framework-id }) ERR_NOT_FOUND))
  )
    (ok {
      framework-name: (get name framework),
      abandonments: (get caused-abandonments framework),
      correlation-pct: (get correlation-percentage correlation),
      is-high-correlation: (is-high-correlation (get correlation-percentage correlation))
    })
  )
)

