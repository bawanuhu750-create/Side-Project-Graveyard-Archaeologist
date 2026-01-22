;; title: initial-commit-enthusiasm-metric
;; version: 1.0.0
;; summary: Analyzes first-day commit velocity vs weeks-of-silence ratio
;; description: Tracks project commitment patterns by measuring initial enthusiasm
;;              against subsequent inactivity periods to calculate developer
;;              engagement half-life and commitment decay rates.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PROJECT_EXISTS (err u101))
(define-constant ERR_PROJECT_NOT_FOUND (err u102))
(define-constant ERR_INVALID_DATA (err u103))
(define-constant ERR_CALCULATION_ERROR (err u104))
(define-constant MIN_COMMITS u1)
(define-constant MAX_SILENCE_WEEKS u520) ;; ~10 years
(define-constant ENTHUSIASM_THRESHOLD u10)
(define-constant DECAY_MULTIPLIER u100)

;; Data Variables
(define-data-var total-projects uint u0)
(define-data-var total-abandoned uint u0)
(define-data-var global-avg-enthusiasm uint u0)

;; Data Maps
(define-map projects
  { project-id: uint }
  {
    owner: principal,
    project-name: (string-ascii 50),
    first-day-commits: uint,
    silence-weeks: uint,
    enthusiasm-score: uint,
    half-life-days: uint,
    decay-rate: uint,
    is-abandoned: bool,
    created-at: uint,
    last-updated: uint
  }
)

(define-map user-projects
  { user: principal }
  { project-ids: (list 100 uint) }
)

(define-map project-metrics
  { project-id: uint }
  {
    total-updates: uint,
    avg-silence: uint,
    max-silence: uint,
    commitment-score: uint
  }
)

;; Private Functions

(define-private (calculate-enthusiasm-score (commits uint) (silence uint))
  (if (is-eq silence u0)
    (* commits ENTHUSIASM_THRESHOLD)
    (/ (* commits DECAY_MULTIPLIER) silence)
  )
)

(define-private (calculate-half-life (initial-commits uint) (weeks-silent uint))
  (if (is-eq weeks-silent u0)
    u0
    (let (
      (daily-commits (/ initial-commits u1))
      (days-silent (* weeks-silent u7))
    )
      (if (> daily-commits u0)
        (/ days-silent (/ daily-commits u2))
        days-silent
      )
    )
  )
)

(define-private (calculate-decay-rate (enthusiasm uint) (weeks uint))
  (if (is-eq weeks u0)
    u0
    (let (
      (time-factor (* weeks u7))
    )
      (if (> time-factor u0)
        (/ (* (- DECAY_MULTIPLIER enthusiasm) DECAY_MULTIPLIER) time-factor)
        u0
      )
    )
  )
)

(define-private (is-project-abandoned (silence-weeks uint) (enthusiasm uint))
  (or 
    (>= silence-weeks u12) ;; 3+ months silence
    (< enthusiasm u5)      ;; Very low enthusiasm
  )
)

(define-private (add-project-to-user (user principal) (project-id uint))
  (let (
    (current-projects (default-to { project-ids: (list) } (map-get? user-projects { user: user })))
    (updated-list (unwrap! (as-max-len? (append (get project-ids current-projects) project-id) u100) false))
  )
    (map-set user-projects { user: user } { project-ids: updated-list })
    true
  )
)

;; Public Functions

(define-public (register-project 
  (project-name (string-ascii 50))
  (first-day-commits uint)
  (silence-weeks uint)
)
  (let (
    (project-id (+ (var-get total-projects) u1))
    (enthusiasm (calculate-enthusiasm-score first-day-commits silence-weeks))
    (half-life (calculate-half-life first-day-commits silence-weeks))
    (decay (calculate-decay-rate enthusiasm silence-weeks))
    (abandoned (is-project-abandoned silence-weeks enthusiasm))
  )
    (asserts! (>= first-day-commits MIN_COMMITS) ERR_INVALID_DATA)
    (asserts! (<= silence-weeks MAX_SILENCE_WEEKS) ERR_INVALID_DATA)
    
    (map-set projects
      { project-id: project-id }
      {
        owner: tx-sender,
        project-name: project-name,
        first-day-commits: first-day-commits,
        silence-weeks: silence-weeks,
        enthusiasm-score: enthusiasm,
        half-life-days: half-life,
        decay-rate: decay,
        is-abandoned: abandoned,
        created-at: stacks-block-height,
        last-updated: stacks-block-height
      }
    )
    
    (map-set project-metrics
      { project-id: project-id }
      {
        total-updates: u1,
        avg-silence: silence-weeks,
        max-silence: silence-weeks,
        commitment-score: enthusiasm
      }
    )
    
    (add-project-to-user tx-sender project-id)
    (var-set total-projects project-id)
    
    (if abandoned
      (var-set total-abandoned (+ (var-get total-abandoned) u1))
      true
    )
    
    (ok project-id)
  )
)

(define-public (update-project-status
  (project-id uint)
  (new-silence-weeks uint)
)
  (let (
    (project (unwrap! (map-get? projects { project-id: project-id }) ERR_PROJECT_NOT_FOUND))
    (metrics (unwrap! (map-get? project-metrics { project-id: project-id }) ERR_PROJECT_NOT_FOUND))
  )
    (asserts! (is-eq (get owner project) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (<= new-silence-weeks MAX_SILENCE_WEEKS) ERR_INVALID_DATA)
    
    (let (
      (new-enthusiasm (calculate-enthusiasm-score (get first-day-commits project) new-silence-weeks))
      (new-half-life (calculate-half-life (get first-day-commits project) new-silence-weeks))
      (new-decay (calculate-decay-rate new-enthusiasm new-silence-weeks))
      (new-abandoned (is-project-abandoned new-silence-weeks new-enthusiasm))
      (was-abandoned (get is-abandoned project))
      (update-count (+ (get total-updates metrics) u1))
      (new-avg-silence (/ (+ (* (get avg-silence metrics) (get total-updates metrics)) new-silence-weeks) update-count))
      (new-max-silence (if (> new-silence-weeks (get max-silence metrics)) new-silence-weeks (get max-silence metrics)))
    )
      (map-set projects
        { project-id: project-id }
        (merge project {
          silence-weeks: new-silence-weeks,
          enthusiasm-score: new-enthusiasm,
          half-life-days: new-half-life,
          decay-rate: new-decay,
          is-abandoned: new-abandoned,
          last-updated: stacks-block-height
        })
      )
      
      (map-set project-metrics
        { project-id: project-id }
        {
          total-updates: update-count,
          avg-silence: new-avg-silence,
          max-silence: new-max-silence,
          commitment-score: new-enthusiasm
        }
      )
      
      (if (and new-abandoned (not was-abandoned))
        (var-set total-abandoned (+ (var-get total-abandoned) u1))
        true
      )
      
      (ok true)
    )
  )
)

;; Read-Only Functions

(define-read-only (get-project (project-id uint))
  (ok (map-get? projects { project-id: project-id }))
)

(define-read-only (get-project-metrics (project-id uint))
  (ok (map-get? project-metrics { project-id: project-id }))
)

(define-read-only (get-user-projects (user principal))
  (ok (map-get? user-projects { user: user }))
)

(define-read-only (get-total-projects)
  (ok (var-get total-projects))
)

(define-read-only (get-total-abandoned)
  (ok (var-get total-abandoned))
)

(define-read-only (get-abandonment-rate)
  (let (
    (total (var-get total-projects))
    (abandoned (var-get total-abandoned))
  )
    (if (is-eq total u0)
      (ok u0)
      (ok (/ (* abandoned u100) total))
    )
  )
)

(define-read-only (calculate-commitment-score (project-id uint))
  (let (
    (project (unwrap! (map-get? projects { project-id: project-id }) ERR_PROJECT_NOT_FOUND))
  )
    (ok (get enthusiasm-score project))
  )
)

