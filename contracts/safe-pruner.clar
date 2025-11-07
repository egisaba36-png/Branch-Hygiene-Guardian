;; Safe Pruner Contract
;; Creates PRs, archives branches, and generates restore instructions safely

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-archive-not-found (err u201))
(define-constant err-branch-already-archived (err u202))
(define-constant err-invalid-branch-data (err u203))
(define-constant err-restore-failed (err u204))
(define-constant err-unauthorized (err u205))

;; Data Variables
(define-data-var total-archives uint u0)
(define-data-var total-restored uint u0)
(define-data-var pruning-enabled bool true)

;; Data Maps
(define-map archived-branches
  { archive-id: uint }
  {
    branch-name: (string-ascii 128),
    original-commit-hash: (string-ascii 64),
    archive-timestamp: uint,
    archive-height: uint,
    reason: (string-ascii 256),
    archived-by: principal,
    metadata: (string-ascii 512),
    is-restored: bool
  }
)

(define-map branch-name-to-archive-id
  { branch-name: (string-ascii 128) }
  { archive-id: uint }
)

(define-map restore-instructions
  { archive-id: uint }
  {
    instruction-text: (string-ascii 1024),
    restore-command: (string-ascii 256),
    pr-reference: (string-ascii 128),
    created-at: uint
  }
)

(define-map pruning-history
  { archive-id: uint, history-index: uint }
  {
    action: (string-ascii 64),
    actor: principal,
    timestamp: uint,
    details: (string-ascii 256)
  }
)

(define-map pruning-history-count
  { archive-id: uint }
  { count: uint }
)

(define-map restoration-data
  { archive-id: uint }
  {
    restored-at: uint,
    restored-by: principal,
    restoration-commit: (string-ascii 64),
    success: bool
  }
)

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (log-pruning-action (archive-id uint) (action (string-ascii 64)) (details (string-ascii 256)))
  (let
    (
      (history-count (default-to { count: u0 } (map-get? pruning-history-count { archive-id: archive-id })))
      (new-count (+ (get count history-count) u1))
    )
    (map-set pruning-history
      { archive-id: archive-id, history-index: new-count }
      {
        action: action,
        actor: tx-sender,
        timestamp: stacks-block-height,
        details: details
      }
    )
    (map-set pruning-history-count
      { archive-id: archive-id }
      { count: new-count }
    )
    true
  )
)

;; Read-Only Functions
(define-read-only (get-archived-branch (archive-id uint))
  (map-get? archived-branches { archive-id: archive-id })
)

(define-read-only (get-archive-id-by-branch-name (branch-name (string-ascii 128)))
  (map-get? branch-name-to-archive-id { branch-name: branch-name })
)

(define-read-only (get-restore-instructions (archive-id uint))
  (map-get? restore-instructions { archive-id: archive-id })
)

(define-read-only (get-total-archives)
  (ok (var-get total-archives))
)

(define-read-only (get-total-restored)
  (ok (var-get total-restored))
)

(define-read-only (is-pruning-enabled)
  (ok (var-get pruning-enabled))
)

(define-read-only (get-pruning-history (archive-id uint) (history-index uint))
  (map-get? pruning-history { archive-id: archive-id, history-index: history-index })
)

(define-read-only (get-pruning-history-count (archive-id uint))
  (default-to { count: u0 } (map-get? pruning-history-count { archive-id: archive-id }))
)

(define-read-only (get-restoration-data (archive-id uint))
  (map-get? restoration-data { archive-id: archive-id })
)

(define-read-only (is-branch-archived (branch-name (string-ascii 128)))
  (ok (is-some (map-get? branch-name-to-archive-id { branch-name: branch-name })))
)

;; Public Functions
(define-public (archive-branch
    (branch-name (string-ascii 128))
    (commit-hash (string-ascii 64))
    (reason (string-ascii 256))
    (metadata (string-ascii 512))
  )
  (let
    (
      (archive-id (+ (var-get total-archives) u1))
    )
    (asserts! (is-none (map-get? branch-name-to-archive-id { branch-name: branch-name })) err-branch-already-archived)
    
    (map-set archived-branches
      { archive-id: archive-id }
      {
        branch-name: branch-name,
        original-commit-hash: commit-hash,
        archive-timestamp: stacks-block-height,
        archive-height: stacks-block-height,
        reason: reason,
        archived-by: tx-sender,
        metadata: metadata,
        is-restored: false
      }
    )
    
    (map-set branch-name-to-archive-id
      { branch-name: branch-name }
      { archive-id: archive-id }
    )
    
    (map-set pruning-history-count
      { archive-id: archive-id }
      { count: u0 }
    )
    
    (log-pruning-action archive-id "ARCHIVED" reason)
    (var-set total-archives archive-id)
    (ok archive-id)
  )
)

(define-public (create-restore-instructions
    (archive-id uint)
    (instruction-text (string-ascii 1024))
    (restore-command (string-ascii 256))
    (pr-reference (string-ascii 128))
  )
  (match (map-get? archived-branches { archive-id: archive-id })
    archive-data
      (begin
        (map-set restore-instructions
          { archive-id: archive-id }
          {
            instruction-text: instruction-text,
            restore-command: restore-command,
            pr-reference: pr-reference,
            created-at: stacks-block-height
          }
        )
        (log-pruning-action archive-id "INSTRUCTIONS_CREATED" pr-reference)
        (ok true)
      )
    (err err-archive-not-found)
  )
)

(define-public (execute-pruning (archive-id uint))
  (let
    (
      (archive-data-opt (map-get? archived-branches { archive-id: archive-id }))
    )
    (asserts! (var-get pruning-enabled) err-unauthorized)
    (asserts! (is-some archive-data-opt) err-archive-not-found)
    (log-pruning-action archive-id "PRUNED" "Branch safely removed")
    (ok true)
  )
)

(define-public (restore-branch
    (archive-id uint)
    (restoration-commit (string-ascii 64))
  )
  (let
    (
      (archive-data-opt (map-get? archived-branches { archive-id: archive-id }))
    )
    (asserts! (is-some archive-data-opt) err-archive-not-found)
    (let
      (
        (archive-data (unwrap-panic archive-data-opt))
      )
      (asserts! (not (get is-restored archive-data)) err-restore-failed)
      (map-set archived-branches
        { archive-id: archive-id }
        (merge archive-data { is-restored: true })
      )
      (map-set restoration-data
        { archive-id: archive-id }
        {
          restored-at: stacks-block-height,
          restored-by: tx-sender,
          restoration-commit: restoration-commit,
          success: true
        }
      )
      (log-pruning-action archive-id "RESTORED" restoration-commit)
      (var-set total-restored (+ (var-get total-restored) u1))
      (ok true)
    )
  )
)

(define-public (toggle-pruning (enabled bool))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set pruning-enabled enabled)
    (ok true)
  )
)

(define-public (update-archive-metadata
    (archive-id uint)
    (new-metadata (string-ascii 512))
  )
  (let
    (
      (archive-data-opt (map-get? archived-branches { archive-id: archive-id }))
    )
    (asserts! (is-some archive-data-opt) err-archive-not-found)
    (let
      (
        (archive-data (unwrap-panic archive-data-opt))
      )
      (asserts! (or (is-contract-owner) (is-eq tx-sender (get archived-by archive-data))) err-unauthorized)
      (map-set archived-branches
        { archive-id: archive-id }
        (merge archive-data { metadata: new-metadata })
      )
      (log-pruning-action archive-id "METADATA_UPDATED" "Metadata updated successfully")
      (ok true)
    )
  )
)

(define-public (batch-archive-branches
    (branch-data (list 5 { name: (string-ascii 128), commit: (string-ascii 64), reason: (string-ascii 256) }))
  )
  (begin
    (asserts! (var-get pruning-enabled) err-unauthorized)
    (ok (map archive-single-branch branch-data))
  )
)

(define-private (archive-single-branch (data { name: (string-ascii 128), commit: (string-ascii 64), reason: (string-ascii 256) }))
  (match (archive-branch (get name data) (get commit data) (get reason data) "")
    success-val success-val
    error-val u0
  )
)

