;; title: merge-to-main-temporal-proximity-risk
;; version: 1.0.0
;; summary: Calculates deployment risk based on temporal proximity to 5pm Friday
;; description: This contract tracks deployment attempts and calculates risk scores
;;              based on timing, confidence levels, and historical patterns.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_TIME (err u101))
(define-constant ERR_INVALID_CONFIDENCE (err u102))
(define-constant ERR_DEPLOYMENT_NOT_FOUND (err u103))
(define-constant ERR_INVALID_DAY (err u104))
(define-constant ERR_INVALID_HOUR (err u105))

;; Risk thresholds
(define-constant FRIDAY_DAY u5)
(define-constant DANGER_ZONE_START_HOUR u16) ;; 4 PM
(define-constant WORK_END_HOUR u17) ;; 5 PM
(define-constant MAX_RISK_SCORE u10000)
(define-constant HIGH_RISK_THRESHOLD u7500)
(define-constant MEDIUM_RISK_THRESHOLD u5000)
(define-constant LOW_RISK_THRESHOLD u2500)

;; Data variables
(define-data-var deployment-counter uint u0)
(define-data-var total-deployments uint u0)
(define-data-var total-friday-deployments uint u0)
(define-data-var total-danger-zone-deployments uint u0)
(define-data-var cumulative-risk-score uint u0)

;; Data structures
(define-map deployments
  { deployment-id: uint }
  {
    deployer: principal,
    day-of-week: uint,
    hour-of-day: uint,
    minute: uint,
    confidence-level: uint,
    risk-score: uint,
    was-friday: bool,
    was-danger-zone: bool,
    deployment-timestamp: uint,
    description: (string-ascii 256)
  }
)

(define-map developer-stats
  { developer: principal }
  {
    total-deployments: uint,
    friday-deployments: uint,
    danger-zone-deployments: uint,
    average-risk-score: uint,
    highest-risk-score: uint,
    total-risk-accumulated: uint
  }
)

(define-map daily-deployment-count
  { day: uint }
  { count: uint }
)

(define-map hourly-deployment-count
  { hour: uint }
  { count: uint }
)

;; Private functions

(define-private (calculate-time-risk (day uint) (hour uint) (minute uint))
  (let
    (
      (is-friday (is-eq day FRIDAY_DAY))
      (minutes-until-5pm (if (< hour WORK_END_HOUR)
                            (+ (* (- WORK_END_HOUR hour) u60) (- u60 minute))
                            u0))
      (time-multiplier (if is-friday
                          (if (<= minutes-until-5pm u30) u100
                            (if (<= minutes-until-5pm u60) u80
                            (if (<= minutes-until-5pm u120) u60
                            (if (<= minutes-until-5pm u180) u40 u20))))
                          (if (>= hour DANGER_ZONE_START_HOUR) u30 u10)))
    )
    time-multiplier
  )
)

(define-private (calculate-confidence-risk (confidence uint))
  (if (> confidence u90) u100
    (if (> confidence u75) u70
    (if (> confidence u50) u40
    (if (> confidence u25) u20 u10))))
)

(define-private (calculate-combined-risk (time-risk uint) (confidence-risk uint))
  (let
    (
      (base-risk (* time-risk confidence-risk))
      (overconfidence-penalty (if (and (> confidence-risk u80) (> time-risk u60))
                                 u500
                                 u0))
    )
    (+ base-risk overconfidence-penalty)
  )
)

(define-private (update-developer-stats (developer principal) (risk-score uint) (is-friday bool) (is-danger-zone bool))
  (let
    (
      (current-stats (default-to
        { total-deployments: u0, friday-deployments: u0, danger-zone-deployments: u0,
          average-risk-score: u0, highest-risk-score: u0, total-risk-accumulated: u0 }
        (map-get? developer-stats { developer: developer })))
      (new-total (+ (get total-deployments current-stats) u1))
      (new-friday (if is-friday (+ (get friday-deployments current-stats) u1)
                                 (get friday-deployments current-stats)))
      (new-danger (if is-danger-zone (+ (get danger-zone-deployments current-stats) u1)
                                      (get danger-zone-deployments current-stats)))
      (new-total-risk (+ (get total-risk-accumulated current-stats) risk-score))
      (new-avg-risk (/ new-total-risk new-total))
      (new-highest (if (> risk-score (get highest-risk-score current-stats))
                      risk-score
                      (get highest-risk-score current-stats)))
    )
    (map-set developer-stats
      { developer: developer }
      {
        total-deployments: new-total,
        friday-deployments: new-friday,
        danger-zone-deployments: new-danger,
        average-risk-score: new-avg-risk,
        highest-risk-score: new-highest,
        total-risk-accumulated: new-total-risk
      }
    )
  )
)

(define-private (increment-daily-count (day uint))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? daily-deployment-count { day: day })))
    )
    (map-set daily-deployment-count
      { day: day }
      { count: (+ (get count current-count) u1) }
    )
  )
)

(define-private (increment-hourly-count (hour uint))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? hourly-deployment-count { hour: hour })))
    )
    (map-set hourly-deployment-count
      { hour: hour }
      { count: (+ (get count current-count) u1) }
    )
  )
)

;; Public functions

(define-public (record-deployment (day uint) (hour uint) (minute uint) (confidence uint) (description (string-ascii 256)))
  (let
    (
      (deployment-id (+ (var-get deployment-counter) u1))
      (is-friday (is-eq day FRIDAY_DAY))
      (is-danger-zone (and is-friday (>= hour DANGER_ZONE_START_HOUR)))
      (time-risk (calculate-time-risk day hour minute))
      (confidence-risk (calculate-confidence-risk confidence))
      (risk-score (calculate-combined-risk time-risk confidence-risk))
    )
    (asserts! (and (>= day u1) (<= day u7)) ERR_INVALID_DAY)
    (asserts! (and (>= hour u0) (<= hour u23)) ERR_INVALID_HOUR)
    (asserts! (and (>= minute u0) (<= minute u59)) ERR_INVALID_TIME)
    (asserts! (and (>= confidence u0) (<= confidence u100)) ERR_INVALID_CONFIDENCE)
    
    (map-set deployments
      { deployment-id: deployment-id }
      {
        deployer: tx-sender,
        day-of-week: day,
        hour-of-day: hour,
        minute: minute,
        confidence-level: confidence,
        risk-score: risk-score,
        was-friday: is-friday,
        was-danger-zone: is-danger-zone,
        deployment-timestamp: stacks-block-height,
        description: description
      }
    )
    
    (var-set deployment-counter deployment-id)
    (var-set total-deployments (+ (var-get total-deployments) u1))
    (if is-friday (var-set total-friday-deployments (+ (var-get total-friday-deployments) u1)) true)
    (if is-danger-zone (var-set total-danger-zone-deployments (+ (var-get total-danger-zone-deployments) u1)) true)
    (var-set cumulative-risk-score (+ (var-get cumulative-risk-score) risk-score))
    
    (update-developer-stats tx-sender risk-score is-friday is-danger-zone)
    (increment-daily-count day)
    (increment-hourly-count hour)
    
    (ok { deployment-id: deployment-id, risk-score: risk-score })
  )
)

;; Read-only functions

(define-read-only (get-deployment (deployment-id uint))
  (ok (map-get? deployments { deployment-id: deployment-id }))
)

(define-read-only (get-developer-stats (developer principal))
  (ok (map-get? developer-stats { developer: developer }))
)

(define-read-only (get-global-stats)
  (ok {
    total-deployments: (var-get total-deployments),
    total-friday-deployments: (var-get total-friday-deployments),
    total-danger-zone-deployments: (var-get total-danger-zone-deployments),
    cumulative-risk-score: (var-get cumulative-risk-score),
    average-risk-score: (if (> (var-get total-deployments) u0)
                           (/ (var-get cumulative-risk-score) (var-get total-deployments))
                           u0)
  })
)

(define-read-only (get-daily-count (day uint))
  (ok (map-get? daily-deployment-count { day: day }))
)

(define-read-only (get-hourly-count (hour uint))
  (ok (map-get? hourly-deployment-count { hour: hour }))
)

(define-read-only (calculate-risk-preview (day uint) (hour uint) (minute uint) (confidence uint))
  (let
    (
      (time-risk (calculate-time-risk day hour minute))
      (confidence-risk (calculate-confidence-risk confidence))
      (risk-score (calculate-combined-risk time-risk confidence-risk))
    )
    (ok {
      risk-score: risk-score,
      risk-level: (if (>= risk-score HIGH_RISK_THRESHOLD) "CRITICAL"
                    (if (>= risk-score MEDIUM_RISK_THRESHOLD) "HIGH"
                    (if (>= risk-score LOW_RISK_THRESHOLD) "MEDIUM" "LOW")))
    })
  )
)

(define-read-only (get-deployment-count)
  (ok (var-get deployment-counter))
)
