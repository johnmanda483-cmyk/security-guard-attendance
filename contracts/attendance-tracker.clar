;; Security Guard Attendance Verification System
;; A blockchain-based attendance tracking system with GPS verification

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_COORDINATES (err u102))
(define-constant ERR_CHECKPOINT_INACTIVE (err u103))
(define-constant ERR_LOCATION_TOO_FAR (err u104))
(define-constant ERR_SHIFT_NOT_ACTIVE (err u105))
(define-constant ERR_ALREADY_CHECKED_IN (err u106))
(define-constant ERR_CHECKPOINT_EXISTS (err u107))
(define-constant ERR_INVALID_SHIFT_TIME (err u108))
(define-constant ERR_SHIFT_ALREADY_COMPLETED (err u109))
(define-constant ERR_NOT_ASSIGNED_GUARD (err u110))
(define-constant ERR_INVALID_TOLERANCE (err u111))

;; Coordinate precision multiplier (6 decimal places)
(define-constant COORDINATE_MULTIPLIER u1000000)
(define-constant MAX_LATITUDE 90000000)
(define-constant MIN_LATITUDE u0)
(define-constant MAX_LONGITUDE 180000000)
(define-constant MIN_LONGITUDE u0)

;; Data Variables
(define-data-var checkpoint-counter uint u0)
(define-data-var attendance-counter uint u0)
(define-data-var shift-counter uint u0)
(define-data-var contract-admin principal CONTRACT_OWNER)

;; Data Maps

;; Checkpoint location storage
(define-map checkpoints
  { checkpoint-id: uint }
  {
    name: (string-ascii 100),
    latitude: int,
    longitude: int,
    tolerance-radius: uint,
    is-active: bool,
    created-at: uint,
    created-by: principal
  }
)

;; Attendance record storage
(define-map attendance-records
  { record-id: uint }
  {
    guard: principal,
    checkpoint-id: uint,
    recorded-latitude: int,
    recorded-longitude: int,
    block-height: uint,
    timestamp: uint,
    shift-id: (optional uint),
    verified: bool
  }
)

;; Shift schedule storage
(define-map shifts
  { shift-id: uint }
  {
    assigned-guard: principal,
    scheduled-start: uint,
    scheduled-end: uint,
    actual-start: (optional uint),
    actual-end: (optional uint),
    status: (string-ascii 20),
    required-checkpoints: (list 10 uint),
    completed-checkpoints: (list 10 uint)
  }
)

;; Guard-to-attendance mapping for quick lookups
(define-map guard-attendance-index
  { guard: principal, date: uint }
  { record-ids: (list 50 uint) }
)

;; Checkpoint-to-attendance mapping
(define-map checkpoint-attendance-index
  { checkpoint-id: uint, date: uint }
  { record-ids: (list 100 uint) }
)

;; Admin authorization map
(define-map authorized-admins
  { admin: principal }
  { authorized: bool }
)

;; Guard authorization map
(define-map authorized-guards
  { guard: principal }
  { authorized: bool, registered-at: uint }
)

;; Private Functions

;; Calculate absolute value
(define-private (abs-value (value int))
  (if (< value 0)
    (* value -1)
    value
  )
)

;; Check if coordinates are valid
(define-private (is-valid-coordinate (latitude int) (longitude int))
  (and
    (and (>= latitude -90000000) (<= latitude 90000000))
    (and (>= longitude -180000000) (<= longitude 180000000))
  )
)

;; Verify location is within tolerance (using simplified distance check)
(define-private (verify-location (checkpoint-id uint) (recorded-lat int) (recorded-lon int))
  (match (map-get? checkpoints { checkpoint-id: checkpoint-id })
    checkpoint
    (let
      (
        (lat-diff (abs-value (- (get latitude checkpoint) recorded-lat)))
        (lon-diff (abs-value (- (get longitude checkpoint) recorded-lon)))
        (tolerance (to-int (get tolerance-radius checkpoint)))
      )
      ;; Simple Manhattan distance check - sum of absolute differences
      ;; More efficient than Euclidean and suitable for small distances
      (<= (+ lat-diff lon-diff) (* tolerance 2))
    )
    false
  )
)

;; Check if principal is admin
(define-private (is-admin (principal-check principal))
  (or
    (is-eq principal-check (var-get contract-admin))
    (default-to false (get authorized (map-get? authorized-admins { admin: principal-check })))
  )
)

;; Check if principal is authorized guard
(define-private (is-authorized-guard (principal-check principal))
  (default-to false (get authorized (map-get? authorized-guards { guard: principal-check })))
)

;; Get current date (simplified as block height / 144 for daily blocks)
(define-private (get-current-date (current-block uint))
  (/ current-block u144)
)

;; Public Functions - Admin

;; Initialize contract with admin
(define-public (set-contract-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)
    (var-set contract-admin new-admin)
    (ok true)
  )
)

;; Add authorized admin
(define-public (add-admin (new-admin principal))
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (map-set authorized-admins { admin: new-admin } { authorized: true })
    (ok true)
  )
)

;; Remove authorized admin
(define-public (remove-admin (admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)
    (map-set authorized-admins { admin: admin } { authorized: false })
    (ok true)
  )
)

;; Register authorized guard
(define-public (register-guard (guard principal))
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (map-set authorized-guards 
      { guard: guard } 
      { authorized: true, registered-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Deactivate guard
(define-public (deactivate-guard (guard principal))
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (map-set authorized-guards 
      { guard: guard } 
      { authorized: false, registered-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Add checkpoint location
(define-public (add-checkpoint (name (string-ascii 100)) (latitude int) (longitude int) (tolerance-radius uint))
  (let
    (
      (new-checkpoint-id (+ (var-get checkpoint-counter) u1))
    )
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-valid-coordinate latitude longitude) ERR_INVALID_COORDINATES)
    (asserts! (> tolerance-radius u0) ERR_INVALID_TOLERANCE)
    (asserts! (is-none (map-get? checkpoints { checkpoint-id: new-checkpoint-id })) ERR_CHECKPOINT_EXISTS)
    
    (map-set checkpoints
      { checkpoint-id: new-checkpoint-id }
      {
        name: name,
        latitude: latitude,
        longitude: longitude,
        tolerance-radius: tolerance-radius,
        is-active: true,
        created-at: stacks-block-height,
        created-by: tx-sender
      }
    )
    (var-set checkpoint-counter new-checkpoint-id)
    (ok new-checkpoint-id)
  )
)

;; Update checkpoint status
(define-public (set-checkpoint-status (checkpoint-id uint) (is-active bool))
  (let
    (
      (checkpoint (unwrap! (map-get? checkpoints { checkpoint-id: checkpoint-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (map-set checkpoints
      { checkpoint-id: checkpoint-id }
      (merge checkpoint { is-active: is-active })
    )
    (ok true)
  )
)

;; Update checkpoint tolerance
(define-public (update-checkpoint-tolerance (checkpoint-id uint) (new-tolerance uint))
  (let
    (
      (checkpoint (unwrap! (map-get? checkpoints { checkpoint-id: checkpoint-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> new-tolerance u0) ERR_INVALID_TOLERANCE)
    (map-set checkpoints
      { checkpoint-id: checkpoint-id }
      (merge checkpoint { tolerance-radius: new-tolerance })
    )
    (ok true)
  )
)

;; Create shift schedule
(define-public (create-shift 
  (guard principal) 
  (scheduled-start uint) 
  (scheduled-end uint)
  (required-checkpoints (list 10 uint))
)
  (let
    (
      (new-shift-id (+ (var-get shift-counter) u1))
    )
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-authorized-guard guard) ERR_UNAUTHORIZED)
    (asserts! (< scheduled-start scheduled-end) ERR_INVALID_SHIFT_TIME)
    
    (map-set shifts
      { shift-id: new-shift-id }
      {
        assigned-guard: guard,
        scheduled-start: scheduled-start,
        scheduled-end: scheduled-end,
        actual-start: none,
        actual-end: none,
        status: "scheduled",
        required-checkpoints: required-checkpoints,
        completed-checkpoints: (list)
      }
    )
    (var-set shift-counter new-shift-id)
    (ok new-shift-id)
  )
)

;; Update shift status
(define-public (update-shift-status (shift-id uint) (new-status (string-ascii 20)))
  (let
    (
      (shift (unwrap! (map-get? shifts { shift-id: shift-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (map-set shifts
      { shift-id: shift-id }
      (merge shift { status: new-status })
    )
    (ok true)
  )
)

;; Public Functions - Guard

;; Record attendance at checkpoint
(define-public (record-attendance 
  (checkpoint-id uint) 
  (recorded-latitude int) 
  (recorded-longitude int)
  (shift-id-opt (optional uint))
)
  (let
    (
      (new-record-id (+ (var-get attendance-counter) u1))
      (checkpoint (unwrap! (map-get? checkpoints { checkpoint-id: checkpoint-id }) ERR_NOT_FOUND))
      (current-date (get-current-date stacks-block-height))
    )
    (asserts! (is-authorized-guard tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active checkpoint) ERR_CHECKPOINT_INACTIVE)
    (asserts! (is-valid-coordinate recorded-latitude recorded-longitude) ERR_INVALID_COORDINATES)
    (asserts! (verify-location checkpoint-id recorded-latitude recorded-longitude) ERR_LOCATION_TOO_FAR)
    
    ;; If shift-id provided, verify guard is assigned to shift
    (match shift-id-opt
      shift-id
      (let
        (
          (shift (unwrap! (map-get? shifts { shift-id: shift-id }) ERR_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get assigned-guard shift)) ERR_NOT_ASSIGNED_GUARD)
        (asserts! (is-eq (get status shift) "active") ERR_SHIFT_NOT_ACTIVE)
        true
      )
      true
    )
    
    ;; Store attendance record
    (map-set attendance-records
      { record-id: new-record-id }
      {
        guard: tx-sender,
        checkpoint-id: checkpoint-id,
        recorded-latitude: recorded-latitude,
        recorded-longitude: recorded-longitude,
        block-height: stacks-block-height,
        timestamp: stacks-block-height,
        shift-id: shift-id-opt,
        verified: true
      }
    )
    
    ;; Update guard attendance index
    (map-set guard-attendance-index
      { guard: tx-sender, date: current-date }
      { record-ids: (unwrap-panic (as-max-len? 
        (append 
          (default-to (list) 
            (get record-ids (map-get? guard-attendance-index { guard: tx-sender, date: current-date })))
          new-record-id
        ) u50)) }
    )
    
    ;; Update checkpoint attendance index
    (map-set checkpoint-attendance-index
      { checkpoint-id: checkpoint-id, date: current-date }
      { record-ids: (unwrap-panic (as-max-len? 
        (append 
          (default-to (list) 
            (get record-ids (map-get? checkpoint-attendance-index { checkpoint-id: checkpoint-id, date: current-date })))
          new-record-id
        ) u100)) }
    )
    
    (var-set attendance-counter new-record-id)
    (ok new-record-id)
  )
)

;; Start shift
(define-public (start-shift (shift-id uint))
  (let
    (
      (shift (unwrap! (map-get? shifts { shift-id: shift-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get assigned-guard shift)) ERR_NOT_ASSIGNED_GUARD)
    (asserts! (is-eq (get status shift) "scheduled") ERR_SHIFT_NOT_ACTIVE)
    
    (map-set shifts
      { shift-id: shift-id }
      (merge shift { 
        actual-start: (some stacks-block-height),
        status: "active"
      })
    )
    (ok true)
  )
)

;; End shift
(define-public (end-shift (shift-id uint))
  (let
    (
      (shift (unwrap! (map-get? shifts { shift-id: shift-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get assigned-guard shift)) ERR_NOT_ASSIGNED_GUARD)
    (asserts! (is-eq (get status shift) "active") ERR_SHIFT_NOT_ACTIVE)
    
    (map-set shifts
      { shift-id: shift-id }
      (merge shift { 
        actual-end: (some stacks-block-height),
        status: "completed"
      })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get checkpoint details
(define-read-only (get-checkpoint (checkpoint-id uint))
  (map-get? checkpoints { checkpoint-id: checkpoint-id })
)

;; Get attendance record
(define-read-only (get-attendance-record (record-id uint))
  (map-get? attendance-records { record-id: record-id })
)

;; Get shift details
(define-read-only (get-shift (shift-id uint))
  (map-get? shifts { shift-id: shift-id })
)

;; Get guard attendance for specific date
(define-read-only (get-guard-attendance (guard principal) (date uint))
  (map-get? guard-attendance-index { guard: guard, date: date })
)

;; Get checkpoint attendance for specific date
(define-read-only (get-checkpoint-attendance (checkpoint-id uint) (date uint))
  (map-get? checkpoint-attendance-index { checkpoint-id: checkpoint-id, date: date })
)

;; Get total checkpoints
(define-read-only (get-checkpoint-count)
  (ok (var-get checkpoint-counter))
)

;; Get total attendance records
(define-read-only (get-attendance-count)
  (ok (var-get attendance-counter))
)

;; Get total shifts
(define-read-only (get-shift-count)
  (ok (var-get shift-counter))
)

;; Check if guard is authorized
(define-read-only (check-guard-authorization (guard principal))
  (ok (is-authorized-guard guard))
)

;; Check if principal is admin
(define-read-only (check-admin-authorization (principal-check principal))
  (ok (is-admin principal-check))
)

;; Get contract admin
(define-read-only (get-contract-admin)
  (ok (var-get contract-admin))
)

;; Verify attendance record authenticity
(define-read-only (verify-attendance-authenticity (record-id uint))
  (match (map-get? attendance-records { record-id: record-id })
    record
    (ok {
      exists: true,
      guard: (get guard record),
      checkpoint-id: (get checkpoint-id record),
      verified: (get verified record),
      block-height: (get block-height record)
    })
    (ok { exists: false, guard: tx-sender, checkpoint-id: u0, verified: false, block-height: u0 })
  )
)

;; title: attendance-tracker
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

