;; title: rollback-shame-accumulator
;; version: 1.0.0
;; summary: Tracks 'fixed it!' -> 'rolling back' -> 'fixed for real' -> 'rolling back again' cycles
;; description: This contract monitors rollback events and calculates shame scores
;;              based on the frequency and patterns of deployment failures.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_DEPLOYMENT (err u201))
(define-constant ERR_INVALID_STATUS (err u202))
(define-constant ERR_ROLLBACK_NOT_FOUND (err u203))
(define-constant ERR_CYCLE_NOT_FOUND (err u204))
(define-constant ERR_ALREADY_STABLE (err u205))

;; Status constants
(define-constant STATUS_DEPLOYED u1)
(define-constant STATUS_ROLLED_BACK u2)
(define-constant STATUS_FIXED u3)
(define-constant STATUS_STABLE u4)

;; Shame calculation constants
(define-constant BASE_SHAME_PER_ROLLBACK u100)
(define-constant SHAME_MULTIPLIER_PER_CYCLE u50)
(define-constant RAPID_ROLLBACK_PENALTY u200)
(define-constant WEEKEND_SHAME_MULTIPLIER u150)
(define-constant LATE_NIGHT_SHAME_MULTIPLIER u175)
(define-constant MAX_SHAME_SCORE u100000)

;; Data variables
(define-data-var rollback-counter uint u0)
(define-data-var cycle-counter uint u0)
(define-data-var total-rollbacks uint u0)
(define-data-var total-cycles uint u0)
(define-data-var total-shame-accumulated uint u0)

;; Data structures
(define-map rollback-events
  { rollback-id: uint }
  {
    deployment-id: uint,
    developer: principal,
    rollback-timestamp: uint,
    reason: (string-ascii 256),
    status-before: uint,
    status-after: uint,
    was-weekend: bool,
    was-late-night: bool,
    shame-points: uint
  }
)

(define-map rollback-cycles
  { cycle-id: uint }
  {
    deployment-id: uint,
    developer: principal,
    cycle-start-timestamp: uint,
    cycle-end-timestamp: uint,
    total-rollbacks-in-cycle: uint,
    cycle-status: uint,
    total-shame-points: uint,
    rollback-sequence: (list 10 uint)
  }
)

(define-map deployment-status
  { deployment-id: uint }
  {
    current-status: uint,
    total-rollbacks: uint,
    total-fixes: uint,
    current-cycle-id: uint,
    is-stable: bool,
    first-deployment-time: uint,
    last-update-time: uint
  }
)

(define-map developer-shame-stats
  { developer: principal }
  {
    total-rollbacks: uint,
    total-cycles: uint,
    total-shame-points: uint,
    average-shame-per-rollback: uint,
    worst-cycle-shame: uint,
    weekend-rollbacks: uint,
    late-night-rollbacks: uint
  }
)

(define-map deployment-shame-history
  { deployment-id: uint }
  {
    total-shame: uint,
    rollback-count: uint,
    cycle-count: uint
  }
)

;; Private functions

(define-private (calculate-rollback-shame (cycle-count uint) (is-weekend bool) (is-late-night bool) (time-since-last uint))
  (let
    (
      (base-shame BASE_SHAME_PER_ROLLBACK)
      (cycle-penalty (* cycle-count SHAME_MULTIPLIER_PER_CYCLE))
      (rapid-penalty (if (<= time-since-last u10) RAPID_ROLLBACK_PENALTY u0))
      (weekend-mult (if is-weekend WEEKEND_SHAME_MULTIPLIER u100))
      (late-night-mult (if is-late-night LATE_NIGHT_SHAME_MULTIPLIER u100))
      (base-with-cycle (+ base-shame cycle-penalty rapid-penalty))
      (with-weekend (/ (* base-with-cycle weekend-mult) u100))
      (final-shame (/ (* with-weekend late-night-mult) u100))
    )
    (if (> final-shame MAX_SHAME_SCORE) MAX_SHAME_SCORE final-shame)
  )
)

(define-private (update-developer-shame (developer principal) (shame-points uint) (is-weekend bool) (is-late-night bool))
  (let
    (
      (current-stats (default-to
        { total-rollbacks: u0, total-cycles: u0, total-shame-points: u0,
          average-shame-per-rollback: u0, worst-cycle-shame: u0,
          weekend-rollbacks: u0, late-night-rollbacks: u0 }
        (map-get? developer-shame-stats { developer: developer })))
      (new-total-rollbacks (+ (get total-rollbacks current-stats) u1))
      (new-total-shame (+ (get total-shame-points current-stats) shame-points))
      (new-avg-shame (/ new-total-shame new-total-rollbacks))
      (new-worst (if (> shame-points (get worst-cycle-shame current-stats))
                    shame-points
                    (get worst-cycle-shame current-stats)))
      (new-weekend (if is-weekend (+ (get weekend-rollbacks current-stats) u1)
                                   (get weekend-rollbacks current-stats)))
      (new-late-night (if is-late-night (+ (get late-night-rollbacks current-stats) u1)
                                         (get late-night-rollbacks current-stats)))
    )
    (map-set developer-shame-stats
      { developer: developer }
      {
        total-rollbacks: new-total-rollbacks,
        total-cycles: (get total-cycles current-stats),
        total-shame-points: new-total-shame,
        average-shame-per-rollback: new-avg-shame,
        worst-cycle-shame: new-worst,
        weekend-rollbacks: new-weekend,
        late-night-rollbacks: new-late-night
      }
    )
  )
)

(define-private (increment-cycle-count (developer principal))
  (let
    (
      (current-stats (default-to
        { total-rollbacks: u0, total-cycles: u0, total-shame-points: u0,
          average-shame-per-rollback: u0, worst-cycle-shame: u0,
          weekend-rollbacks: u0, late-night-rollbacks: u0 }
        (map-get? developer-shame-stats { developer: developer })))
    )
    (map-set developer-shame-stats
      { developer: developer }
      {
        total-rollbacks: (get total-rollbacks current-stats),
        total-cycles: (+ (get total-cycles current-stats) u1),
        total-shame-points: (get total-shame-points current-stats),
        average-shame-per-rollback: (get average-shame-per-rollback current-stats),
        worst-cycle-shame: (get worst-cycle-shame current-stats),
        weekend-rollbacks: (get weekend-rollbacks current-stats),
        late-night-rollbacks: (get late-night-rollbacks current-stats)
      }
    )
  )
)

;; Public functions

(define-public (record-rollback (deployment-id uint) (reason (string-ascii 256)) (is-weekend bool) (is-late-night bool))
  (let
    (
      (rollback-id (+ (var-get rollback-counter) u1))
      (deployment-state (default-to
        { current-status: STATUS_DEPLOYED, total-rollbacks: u0, total-fixes: u0,
          current-cycle-id: u0, is-stable: false, first-deployment-time: stacks-block-height,
          last-update-time: stacks-block-height }
        (map-get? deployment-status { deployment-id: deployment-id })))
      (time-since-last (- stacks-block-height (get last-update-time deployment-state)))
      (current-cycle-count (get total-rollbacks deployment-state))
      (shame-points (calculate-rollback-shame current-cycle-count is-weekend is-late-night time-since-last))
    )
    (asserts! (not (get is-stable deployment-state)) ERR_ALREADY_STABLE)
    
    (map-set rollback-events
      { rollback-id: rollback-id }
      {
        deployment-id: deployment-id,
        developer: tx-sender,
        rollback-timestamp: stacks-block-height,
        reason: reason,
        status-before: (get current-status deployment-state),
        status-after: STATUS_ROLLED_BACK,
        was-weekend: is-weekend,
        was-late-night: is-late-night,
        shame-points: shame-points
      }
    )
    
    (map-set deployment-status
      { deployment-id: deployment-id }
      {
        current-status: STATUS_ROLLED_BACK,
        total-rollbacks: (+ (get total-rollbacks deployment-state) u1),
        total-fixes: (get total-fixes deployment-state),
        current-cycle-id: (get current-cycle-id deployment-state),
        is-stable: false,
        first-deployment-time: (get first-deployment-time deployment-state),
        last-update-time: stacks-block-height
      }
    )
    
    (var-set rollback-counter rollback-id)
    (var-set total-rollbacks (+ (var-get total-rollbacks) u1))
    (var-set total-shame-accumulated (+ (var-get total-shame-accumulated) shame-points))
    
    (update-developer-shame tx-sender shame-points is-weekend is-late-night)
    
    (ok { rollback-id: rollback-id, shame-points: shame-points })
  )
)

(define-public (record-fix (deployment-id uint) (description (string-ascii 256)))
  (let
    (
      (deployment-state (unwrap! (map-get? deployment-status { deployment-id: deployment-id })
                                 ERR_INVALID_DEPLOYMENT))
    )
    (asserts! (is-eq (get current-status deployment-state) STATUS_ROLLED_BACK) ERR_INVALID_STATUS)
    
    (map-set deployment-status
      { deployment-id: deployment-id }
      {
        current-status: STATUS_FIXED,
        total-rollbacks: (get total-rollbacks deployment-state),
        total-fixes: (+ (get total-fixes deployment-state) u1),
        current-cycle-id: (get current-cycle-id deployment-state),
        is-stable: false,
        first-deployment-time: (get first-deployment-time deployment-state),
        last-update-time: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (mark-stable (deployment-id uint))
  (let
    (
      (deployment-state (unwrap! (map-get? deployment-status { deployment-id: deployment-id })
                                 ERR_INVALID_DEPLOYMENT))
    )
    (map-set deployment-status
      { deployment-id: deployment-id }
      {
        current-status: STATUS_STABLE,
        total-rollbacks: (get total-rollbacks deployment-state),
        total-fixes: (get total-fixes deployment-state),
        current-cycle-id: (get current-cycle-id deployment-state),
        is-stable: true,
        first-deployment-time: (get first-deployment-time deployment-state),
        last-update-time: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-rollback-event (rollback-id uint))
  (ok (map-get? rollback-events { rollback-id: rollback-id }))
)

(define-read-only (get-deployment-status (deployment-id uint))
  (ok (map-get? deployment-status { deployment-id: deployment-id }))
)

(define-read-only (get-developer-shame-stats (developer principal))
  (ok (map-get? developer-shame-stats { developer: developer }))
)

(define-read-only (get-global-shame-stats)
  (ok {
    total-rollbacks: (var-get total-rollbacks),
    total-cycles: (var-get total-cycles),
    total-shame-accumulated: (var-get total-shame-accumulated),
    average-shame-per-rollback: (if (> (var-get total-rollbacks) u0)
                                    (/ (var-get total-shame-accumulated) (var-get total-rollbacks))
                                    u0)
  })
)

(define-read-only (calculate-shame-preview (cycle-count uint) (is-weekend bool) (is-late-night bool) (time-since-last uint))
  (ok {
    estimated-shame: (calculate-rollback-shame cycle-count is-weekend is-late-night time-since-last)
  })
)

(define-read-only (get-deployment-shame-history (deployment-id uint))
  (ok (map-get? deployment-shame-history { deployment-id: deployment-id }))
)

(define-read-only (get-rollback-count)
  (ok (var-get rollback-counter))
)
