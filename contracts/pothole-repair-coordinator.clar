;; title: pothole-repair-coordinator
;; version: 1.0.0
;; summary: Municipal pothole repair request tracking and coordination system
;; description: Log repair requests, assess severity, prioritize work orders, dispatch repair crews, and track completion status

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-invalid-severity (err u104))
(define-constant err-crew-not-available (err u105))
(define-constant err-already-assigned (err u106))
(define-constant err-invalid-priority (err u107))
(define-constant err-crew-already-exists (err u108))
(define-constant err-request-already-completed (err u109))

;; Status constants
(define-constant status-submitted u1)
(define-constant status-assessed u2)
(define-constant status-assigned u3)
(define-constant status-in-progress u4)
(define-constant status-completed u5)
(define-constant status-cancelled u6)

;; Severity constants
(define-constant severity-minor u1)
(define-constant severity-moderate u2)
(define-constant severity-severe u3)
(define-constant severity-critical u4)

;; Data Variables
(define-data-var request-counter uint u0)
(define-data-var work-order-counter uint u0)
(define-data-var crew-counter uint u0)
(define-data-var priority-weight-severity uint u50)
(define-data-var priority-weight-age uint u30)
(define-data-var priority-weight-location uint u20)

;; Data Maps
(define-map repair-requests
  { request-id: uint }
  {
    reporter: principal,
    location-lat: int,
    location-lon: int,
    address: (string-ascii 200),
    description: (string-ascii 500),
    severity: uint,
    status: uint,
    submitted-at: uint,
    assessed-at: (optional uint),
    completed-at: (optional uint),
    priority-score: uint
  }
)

(define-map work-orders
  { work-order-id: uint }
  {
    request-id: uint,
    assigned-crew-id: (optional uint),
    created-at: uint,
    assigned-at: (optional uint),
    estimated-completion: (optional uint),
    actual-completion: (optional uint),
    status: uint,
    notes: (string-ascii 500)
  }
)

(define-map crews
  { crew-id: uint }
  {
    crew-name: (string-ascii 100),
    supervisor: principal,
    status: (string-ascii 20),
    active-assignment: (optional uint),
    total-completed: uint,
    registered-at: uint
  }
)

(define-map request-to-work-order
  { request-id: uint }
  { work-order-id: uint }
)

(define-map crew-assignments
  { crew-id: uint, work-order-id: uint }
  { assigned-at: uint, status: uint }
)

;; Authorization check
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Priority calculation
(define-private (calculate-priority (severity uint) (age uint))
  (let
    (
      (severity-factor (* severity (var-get priority-weight-severity)))
      (age-factor (* age (var-get priority-weight-age)))
    )
    (+ severity-factor age-factor)
  )
)

;; Validate severity level
(define-private (is-valid-severity (severity uint))
  (and (>= severity severity-minor) (<= severity severity-critical))
)

;; Validate status
(define-private (is-valid-status (status uint))
  (and (>= status status-submitted) (<= status status-cancelled))
)

;; Public Functions

;; Submit a new repair request
(define-public (submit-repair-request
  (location-lat int)
  (location-lon int)
  (address (string-ascii 200))
  (description (string-ascii 500))
  )
  (let
    (
      (request-id (+ (var-get request-counter) u1))
      (current-time block-height)
    )
    (map-set repair-requests
      { request-id: request-id }
      {
        reporter: tx-sender,
        location-lat: location-lat,
        location-lon: location-lon,
        address: address,
        description: description,
        severity: severity-minor,
        status: status-submitted,
        submitted-at: current-time,
        assessed-at: none,
        completed-at: none,
        priority-score: u0
      }
    )
    (var-set request-counter request-id)
    (ok request-id)
  )
)

;; Assess severity of a repair request
(define-public (assess-severity (request-id uint) (severity uint))
  (let
    (
      (request (unwrap! (map-get? repair-requests { request-id: request-id }) err-not-found))
      (age (- block-height (get submitted-at request)))
      (priority (calculate-priority severity age))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-valid-severity severity) err-invalid-severity)
    (asserts! (is-eq (get status request) status-submitted) err-invalid-status)
    (map-set repair-requests
      { request-id: request-id }
      (merge request {
        severity: severity,
        status: status-assessed,
        assessed-at: (some block-height),
        priority-score: priority
      })
    )
    (ok true)
  )
)

;; Create work order for assessed request
(define-public (create-work-order (request-id uint) (notes (string-ascii 500)))
  (let
    (
      (request (unwrap! (map-get? repair-requests { request-id: request-id }) err-not-found))
      (work-order-id (+ (var-get work-order-counter) u1))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-eq (get status request) status-assessed) err-invalid-status)
    (map-set work-orders
      { work-order-id: work-order-id }
      {
        request-id: request-id,
        assigned-crew-id: none,
        created-at: block-height,
        assigned-at: none,
        estimated-completion: none,
        actual-completion: none,
        status: status-assessed,
        notes: notes
      }
    )
    (map-set request-to-work-order
      { request-id: request-id }
      { work-order-id: work-order-id }
    )
    (var-set work-order-counter work-order-id)
    (ok work-order-id)
  )
)

;; Register a new repair crew
(define-public (register-crew (crew-name (string-ascii 100)) (supervisor principal))
  (let
    (
      (crew-id (+ (var-get crew-counter) u1))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (map-set crews
      { crew-id: crew-id }
      {
        crew-name: crew-name,
        supervisor: supervisor,
        status: "available",
        active-assignment: none,
        total-completed: u0,
        registered-at: block-height
      }
    )
    (var-set crew-counter crew-id)
    (ok crew-id)
  )
)

;; Assign crew to work order
(define-public (assign-crew (work-order-id uint) (crew-id uint) (estimated-completion uint))
  (let
    (
      (work-order (unwrap! (map-get? work-orders { work-order-id: work-order-id }) err-not-found))
      (crew (unwrap! (map-get? crews { crew-id: crew-id }) err-not-found))
      (request-id (get request-id work-order))
      (request (unwrap! (map-get? repair-requests { request-id: request-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-eq (get status crew) "available") err-crew-not-available)
    (asserts! (is-none (get assigned-crew-id work-order)) err-already-assigned)
    
    ;; Update work order
    (map-set work-orders
      { work-order-id: work-order-id }
      (merge work-order {
        assigned-crew-id: (some crew-id),
        assigned-at: (some block-height),
        estimated-completion: (some estimated-completion),
        status: status-assigned
      })
    )
    
    ;; Update crew
    (map-set crews
      { crew-id: crew-id }
      (merge crew {
        status: "assigned",
        active-assignment: (some work-order-id)
      })
    )
    
    ;; Update request status
    (map-set repair-requests
      { request-id: request-id }
      (merge request { status: status-assigned })
    )
    
    ;; Record assignment
    (map-set crew-assignments
      { crew-id: crew-id, work-order-id: work-order-id }
      { assigned-at: block-height, status: status-assigned }
    )
    
    (ok true)
  )
)

;; Update work order status to in-progress
(define-public (start-work (work-order-id uint))
  (let
    (
      (work-order (unwrap! (map-get? work-orders { work-order-id: work-order-id }) err-not-found))
      (crew-id (unwrap! (get assigned-crew-id work-order) err-not-found))
      (crew (unwrap! (map-get? crews { crew-id: crew-id }) err-not-found))
      (request-id (get request-id work-order))
      (request (unwrap! (map-get? repair-requests { request-id: request-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get supervisor crew)) err-unauthorized)
    (asserts! (is-eq (get status work-order) status-assigned) err-invalid-status)
    
    (map-set work-orders
      { work-order-id: work-order-id }
      (merge work-order { status: status-in-progress })
    )
    
    (map-set repair-requests
      { request-id: request-id }
      (merge request { status: status-in-progress })
    )
    
    (map-set crew-assignments
      { crew-id: crew-id, work-order-id: work-order-id }
      { assigned-at: block-height, status: status-in-progress }
    )
    
    (ok true)
  )
)

;; Complete repair work
(define-public (complete-repair (work-order-id uint) (completion-notes (string-ascii 500)))
  (let
    (
      (work-order (unwrap! (map-get? work-orders { work-order-id: work-order-id }) err-not-found))
      (crew-id (unwrap! (get assigned-crew-id work-order) err-not-found))
      (crew (unwrap! (map-get? crews { crew-id: crew-id }) err-not-found))
      (request-id (get request-id work-order))
      (request (unwrap! (map-get? repair-requests { request-id: request-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get supervisor crew)) err-unauthorized)
    (asserts! (is-eq (get status work-order) status-in-progress) err-invalid-status)
    
    ;; Update work order
    (map-set work-orders
      { work-order-id: work-order-id }
      (merge work-order {
        status: status-completed,
        actual-completion: (some block-height),
        notes: completion-notes
      })
    )
    
    ;; Update request
    (map-set repair-requests
      { request-id: request-id }
      (merge request {
        status: status-completed,
        completed-at: (some block-height)
      })
    )
    
    ;; Update crew
    (map-set crews
      { crew-id: crew-id }
      (merge crew {
        status: "available",
        active-assignment: none,
        total-completed: (+ (get total-completed crew) u1)
      })
    )
    
    ;; Update assignment
    (map-set crew-assignments
      { crew-id: crew-id, work-order-id: work-order-id }
      { assigned-at: block-height, status: status-completed }
    )
    
    (ok true)
  )
)

;; Override priority for a request
(define-public (override-priority (request-id uint) (new-priority uint))
  (let
    (
      (request (unwrap! (map-get? repair-requests { request-id: request-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> new-priority u0) err-invalid-priority)
    (map-set repair-requests
      { request-id: request-id }
      (merge request { priority-score: new-priority })
    )
    (ok true)
  )
)

;; Deactivate a crew
(define-public (deactivate-crew (crew-id uint))
  (let
    (
      (crew (unwrap! (map-get? crews { crew-id: crew-id }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (get active-assignment crew)) err-already-assigned)
    (map-set crews
      { crew-id: crew-id }
      (merge crew { status: "inactive" })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get repair request details
(define-read-only (get-request-details (request-id uint))
  (map-get? repair-requests { request-id: request-id })
)

;; Get work order details
(define-read-only (get-work-order-details (work-order-id uint))
  (map-get? work-orders { work-order-id: work-order-id })
)

;; Get crew details
(define-read-only (get-crew-details (crew-id uint))
  (map-get? crews { crew-id: crew-id })
)

;; Get work order for request
(define-read-only (get-work-order-for-request (request-id uint))
  (map-get? request-to-work-order { request-id: request-id })
)

;; Get crew assignment info
(define-read-only (get-crew-assignment (crew-id uint) (work-order-id uint))
  (map-get? crew-assignments { crew-id: crew-id, work-order-id: work-order-id })
)

;; Get total requests submitted
(define-read-only (get-total-requests)
  (ok (var-get request-counter))
)

;; Get total work orders created
(define-read-only (get-total-work-orders)
  (ok (var-get work-order-counter))
)

;; Get total crews registered
(define-read-only (get-total-crews)
  (ok (var-get crew-counter))
)

;; Get priority weights
(define-read-only (get-priority-weights)
  (ok {
    severity: (var-get priority-weight-severity),
    age: (var-get priority-weight-age),
    location: (var-get priority-weight-location)
  })
)

