;; Stale Branch Detector Contract
;; Monitors branch activity and identifies stale branches with open drift

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-branch-not-found (err u101))
(define-constant err-branch-exists (err u102))
(define-constant err-invalid-timestamp (err u103))
(define-constant err-invalid-threshold (err u104))

;; Default staleness threshold (30 days in blocks, assuming ~10 min per block)
(define-constant default-staleness-threshold u4320)

;; Data Variables
(define-data-var staleness-threshold uint default-staleness-threshold)
(define-data-var total-branches-monitored uint u0)
(define-data-var total-stale-branches uint u0)

;; Data Maps
(define-map branches
  { branch-id: uint }
  {
    branch-name: (string-ascii 128),
    last-commit-height: uint,
    last-activity-timestamp: uint,
    commit-hash: (string-ascii 64),
    drift-score: uint,
    is-active: bool,
    owner: principal,
    creation-height: uint
  }
)

(define-map branch-name-to-id
  { branch-name: (string-ascii 128) }
  { branch-id: uint }
)

(define-map branch-activity-log
  { branch-id: uint, log-index: uint }
  {
    activity-height: uint,
    activity-type: (string-ascii 32),
    activity-timestamp: uint
  }
)

(define-map branch-activity-count
  { branch-id: uint }
  { count: uint }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (calculate-inactivity-score (last-height uint) (current-height uint))
  (let
    (
      (blocks-inactive (- current-height last-height))
      (threshold (var-get staleness-threshold))
    )
    (if (>= blocks-inactive threshold)
      (/ (* blocks-inactive u100) threshold)
      u0
    )
  )
)

(define-private (increment-stale-count)
  (var-set total-stale-branches (+ (var-get total-stale-branches) u1))
)

;; Read-Only Functions
(define-read-only (get-branch-info (branch-id uint))
  (map-get? branches { branch-id: branch-id })
)

(define-read-only (get-branch-id-by-name (branch-name (string-ascii 128)))
  (map-get? branch-name-to-id { branch-name: branch-name })
)

(define-read-only (is-branch-stale (branch-id uint))
  (match (map-get? branches { branch-id: branch-id })
    branch-data
      (let
        (
          (blocks-inactive (- stacks-block-height (get last-commit-height branch-data)))
          (threshold (var-get staleness-threshold))
        )
        (ok (>= blocks-inactive threshold))
      )
    (err err-branch-not-found)
  )
)

(define-read-only (get-branch-staleness-score (branch-id uint))
  (match (map-get? branches { branch-id: branch-id })
    branch-data
      (ok (calculate-inactivity-score (get last-commit-height branch-data) stacks-block-height))
    (err err-branch-not-found)
  )
)

(define-read-only (get-staleness-threshold)
  (ok (var-get staleness-threshold))
)

(define-read-only (get-total-branches-monitored)
  (ok (var-get total-branches-monitored))
)

(define-read-only (get-total-stale-branches)
  (ok (var-get total-stale-branches))
)

(define-read-only (get-branch-activity (branch-id uint) (log-index uint))
  (map-get? branch-activity-log { branch-id: branch-id, log-index: log-index })
)

(define-read-only (get-branch-activity-count (branch-id uint))
  (default-to { count: u0 } (map-get? branch-activity-count { branch-id: branch-id }))
)

(define-read-only (calculate-drift-metric (branch-id uint) (main-commit-height uint))
  (match (map-get? branches { branch-id: branch-id })
    branch-data
      (let
        (
          (branch-height (get last-commit-height branch-data))
          (drift (if (> main-commit-height branch-height)
                   (- main-commit-height branch-height)
                   u0))
        )
        (ok drift)
      )
    (err err-branch-not-found)
  )
)

;; Public Functions
(define-public (register-branch
    (branch-name (string-ascii 128))
    (commit-hash (string-ascii 64))
    (drift-score uint)
  )
  (let
    (
      (branch-id (+ (var-get total-branches-monitored) u1))
    )
    (asserts! (is-none (map-get? branch-name-to-id { branch-name: branch-name })) err-branch-exists)
    
    (map-set branches
      { branch-id: branch-id }
      {
        branch-name: branch-name,
        last-commit-height: stacks-block-height,
        last-activity-timestamp: stacks-block-height,
        commit-hash: commit-hash,
        drift-score: drift-score,
        is-active: true,
        owner: tx-sender,
        creation-height: stacks-block-height
      }
    )
    
    (map-set branch-name-to-id
      { branch-name: branch-name }
      { branch-id: branch-id }
    )
    
    (map-set branch-activity-count
      { branch-id: branch-id }
      { count: u0 }
    )
    
    (var-set total-branches-monitored branch-id)
    (ok branch-id)
  )
)

(define-public (update-branch-activity
    (branch-id uint)
    (new-commit-hash (string-ascii 64))
    (activity-type (string-ascii 32))
  )
  (match (map-get? branches { branch-id: branch-id })
    branch-data
      (let
        (
          (activity-count (get count (get-branch-activity-count branch-id)))
          (new-count (+ activity-count u1))
        )
        (map-set branches
          { branch-id: branch-id }
          (merge branch-data {
            last-commit-height: stacks-block-height,
            last-activity-timestamp: stacks-block-height,
            commit-hash: new-commit-hash
          })
        )
        
        (map-set branch-activity-log
          { branch-id: branch-id, log-index: new-count }
          {
            activity-height: stacks-block-height,
            activity-type: activity-type,
            activity-timestamp: stacks-block-height
          }
        )
        
        (map-set branch-activity-count
          { branch-id: branch-id }
          { count: new-count }
        )
        
        (ok true)
      )
    (err err-branch-not-found)
  )
)

(define-public (update-drift-score (branch-id uint) (new-drift-score uint))
  (match (map-get? branches { branch-id: branch-id })
    branch-data
      (begin
        (map-set branches
          { branch-id: branch-id }
          (merge branch-data { drift-score: new-drift-score })
        )
        (ok true)
      )
    (err err-branch-not-found)
  )
)

(define-public (mark-branch-inactive (branch-id uint))
  (let
    (
      (branch-data-opt (map-get? branches { branch-id: branch-id }))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-some branch-data-opt) err-branch-not-found)
    (map-set branches
      { branch-id: branch-id }
      (merge (unwrap-panic branch-data-opt) { is-active: false })
    )
    (increment-stale-count)
    (ok true)
  )
)

(define-public (set-staleness-threshold (new-threshold uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> new-threshold u0) err-invalid-threshold)
    (var-set staleness-threshold new-threshold)
    (ok true)
  )
)

(define-public (batch-check-staleness (branch-ids (list 10 uint)))
  (ok (map check-single-staleness branch-ids))
)

(define-private (check-single-staleness (branch-id uint))
  (match (is-branch-stale branch-id)
    is-stale is-stale
    error-val false
  )
)

