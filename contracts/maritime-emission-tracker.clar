;; title: maritime-emission-tracker
;; version: 1.0.0
;; summary: A blockchain-based system for tracking vessel carbon emissions
;; description: SeaTrack enables transparent monitoring of maritime emissions,
;;              vessel registration, voyage tracking, and emission verification

;; ========================================
;; CONSTANTS
;; ========================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-VESSEL-EXISTS (err u101))
(define-constant ERR-VESSEL-NOT-FOUND (err u102))
(define-constant ERR-INVALID-IMO (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-EMISSION-NOT-FOUND (err u105))
(define-constant ERR-ALREADY-VERIFIED (err u106))
(define-constant ERR-VESSEL-INACTIVE (err u107))
(define-constant ERR-INVALID-VOYAGE-ID (err u108))
(define-constant ERR-INVALID-CAPACITY (err u109))
(define-constant ERR-INVALID-DISTANCE (err u110))
(define-constant ERR-INVALID-FUEL (err u111))

;; Emission thresholds (in tons of CO2)
(define-constant EMISSION-THRESHOLD-WARNING u10000)
(define-constant EMISSION-THRESHOLD-CRITICAL u50000)

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; ========================================
;; DATA VARIABLES
;; ========================================

(define-data-var total-vessels-registered uint u0)
(define-data-var total-emissions-recorded uint u0)
(define-data-var total-voyages-completed uint u0)
(define-data-var contract-admin principal CONTRACT-OWNER)

;; ========================================
;; DATA MAPS
;; ========================================

;; Vessel registry: maps IMO number to vessel details
(define-map vessels
  { imo-number: uint }
  {
    vessel-name: (string-ascii 100),
    owner: principal,
    vessel-type: (string-ascii 50),
    capacity-tons: uint,
    registration-date: uint,
    is-active: bool,
    total-emissions: uint,
    voyage-count: uint
  }
)

;; Emission records: maps emission-id to emission details
(define-map emission-records
  { emission-id: uint }
  {
    voyage-id: uint,
    imo-number: uint,
    emission-amount: uint,
    distance-nautical-miles: uint,
    fuel-consumed-tons: uint,
    recording-date: uint,
    departure-port: (string-ascii 50),
    arrival-port: (string-ascii 50),
    is-verified: bool,
    recorded-by: principal
  }
)

;; Voyage tracking: maps voyage-id to IMO number
(define-map voyage-vessel-mapping
  { voyage-id: uint }
  { imo-number: uint }
)

;; Vessel voyage history: maps (imo-number, voyage-index) to emission-id
(define-map vessel-voyage-history
  { imo-number: uint, voyage-index: uint }
  { emission-id: uint }
)

;; Emission ID counter
(define-map emission-id-counter
  { counter-key: (string-ascii 20) }
  { current-id: uint }
)

;; ========================================
;; PRIVATE FUNCTIONS
;; ========================================

;; Get next emission ID
(define-private (get-next-emission-id)
  (let
    (
      (current (default-to u0 (get current-id (map-get? emission-id-counter { counter-key: "emission-counter" }))))
      (next-id (+ current u1))
    )
    (map-set emission-id-counter { counter-key: "emission-counter" } { current-id: next-id })
    next-id
  )
)

;; Validate IMO number (must be greater than 0 and less than 10 million)
(define-private (is-valid-imo (imo uint))
  (and (> imo u0) (< imo u10000000))
)

;; Validate emission amount
(define-private (is-valid-emission (amount uint))
  (> amount u0)
)

;; Validate distance
(define-private (is-valid-distance (distance uint))
  (> distance u0)
)

;; Validate fuel consumption
(define-private (is-valid-fuel (fuel uint))
  (> fuel u0)
)

;; Check if caller is contract admin
(define-private (is-admin (caller principal))
  (is-eq caller (var-get contract-admin))
)

;; Check if caller is vessel owner
(define-private (is-vessel-owner (imo uint) (caller principal))
  (match (map-get? vessels { imo-number: imo })
    vessel (is-eq (get owner vessel) caller)
    false
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - VESSEL MANAGEMENT
;; ========================================

;; Register a new vessel
(define-public (register-vessel 
    (imo-number uint) 
    (vessel-name (string-ascii 100)) 
    (vessel-type (string-ascii 50)) 
    (capacity-tons uint)
  )
  (let
    (
      (vessel-exists (is-some (map-get? vessels { imo-number: imo-number })))
    )
    (asserts! (is-valid-imo imo-number) ERR-INVALID-IMO)
    (asserts! (> capacity-tons u0) ERR-INVALID-CAPACITY)
    (asserts! (not vessel-exists) ERR-VESSEL-EXISTS)
    
    (map-set vessels
      { imo-number: imo-number }
      {
        vessel-name: vessel-name,
        owner: tx-sender,
        vessel-type: vessel-type,
        capacity-tons: capacity-tons,
        registration-date: stacks-block-height,
        is-active: true,
        total-emissions: u0,
        voyage-count: u0
      }
    )
    
    (var-set total-vessels-registered (+ (var-get total-vessels-registered) u1))
    (ok true)
  )
)

;; Update vessel information
(define-public (update-vessel-info 
    (imo-number uint) 
    (new-capacity-tons uint) 
    (new-vessel-type (string-ascii 50))
  )
  (let
    (
      (vessel (unwrap! (map-get? vessels { imo-number: imo-number }) ERR-VESSEL-NOT-FOUND))
    )
    (asserts! (is-vessel-owner imo-number tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> new-capacity-tons u0) ERR-INVALID-CAPACITY)
    
    (map-set vessels
      { imo-number: imo-number }
      (merge vessel { 
        capacity-tons: new-capacity-tons, 
        vessel-type: new-vessel-type 
      })
    )
    (ok true)
  )
)

;; Transfer vessel ownership
(define-public (transfer-vessel-ownership (imo-number uint) (new-owner principal))
  (let
    (
      (vessel (unwrap! (map-get? vessels { imo-number: imo-number }) ERR-VESSEL-NOT-FOUND))
    )
    (asserts! (is-vessel-owner imo-number tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set vessels
      { imo-number: imo-number }
      (merge vessel { owner: new-owner })
    )
    (ok true)
  )
)

;; Deactivate vessel
(define-public (deactivate-vessel (imo-number uint))
  (let
    (
      (vessel (unwrap! (map-get? vessels { imo-number: imo-number }) ERR-VESSEL-NOT-FOUND))
    )
    (asserts! (is-vessel-owner imo-number tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set vessels
      { imo-number: imo-number }
      (merge vessel { is-active: false })
    )
    (ok true)
  )
)

;; Reactivate vessel
(define-public (reactivate-vessel (imo-number uint))
  (let
    (
      (vessel (unwrap! (map-get? vessels { imo-number: imo-number }) ERR-VESSEL-NOT-FOUND))
    )
    (asserts! (is-vessel-owner imo-number tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set vessels
      { imo-number: imo-number }
      (merge vessel { is-active: true })
    )
    (ok true)
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - EMISSION RECORDING
;; ========================================

;; Record emission for a voyage
(define-public (record-emission
    (voyage-id uint)
    (imo-number uint)
    (emission-amount uint)
    (distance-nautical-miles uint)
    (fuel-consumed-tons uint)
    (departure-port (string-ascii 50))
    (arrival-port (string-ascii 50))
  )
  (let
    (
      (vessel (unwrap! (map-get? vessels { imo-number: imo-number }) ERR-VESSEL-NOT-FOUND))
      (emission-id (get-next-emission-id))
      (current-voyage-count (get voyage-count vessel))
    )
    (asserts! (is-vessel-owner imo-number tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active vessel) ERR-VESSEL-INACTIVE)
    (asserts! (> voyage-id u0) ERR-INVALID-VOYAGE-ID)
    (asserts! (is-valid-emission emission-amount) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-distance distance-nautical-miles) ERR-INVALID-DISTANCE)
    (asserts! (is-valid-fuel fuel-consumed-tons) ERR-INVALID-FUEL)
    
    ;; Create emission record
    (map-set emission-records
      { emission-id: emission-id }
      {
        voyage-id: voyage-id,
        imo-number: imo-number,
        emission-amount: emission-amount,
        distance-nautical-miles: distance-nautical-miles,
        fuel-consumed-tons: fuel-consumed-tons,
        recording-date: stacks-block-height,
        departure-port: departure-port,
        arrival-port: arrival-port,
        is-verified: false,
        recorded-by: tx-sender
      }
    )
    
    ;; Map voyage to vessel
    (map-set voyage-vessel-mapping
      { voyage-id: voyage-id }
      { imo-number: imo-number }
    )
    
    ;; Add to vessel voyage history
    (map-set vessel-voyage-history
      { imo-number: imo-number, voyage-index: current-voyage-count }
      { emission-id: emission-id }
    )
    
    ;; Update vessel totals
    (map-set vessels
      { imo-number: imo-number }
      (merge vessel {
        total-emissions: (+ (get total-emissions vessel) emission-amount),
        voyage-count: (+ current-voyage-count u1)
      })
    )
    
    ;; Update global counters
    (var-set total-emissions-recorded (+ (var-get total-emissions-recorded) u1))
    (var-set total-voyages-completed (+ (var-get total-voyages-completed) u1))
    
    (ok emission-id)
  )
)

;; Verify emission record (admin only)
(define-public (verify-emission-record (emission-id uint))
  (let
    (
      (emission (unwrap! (map-get? emission-records { emission-id: emission-id }) ERR-EMISSION-NOT-FOUND))
    )
    (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-verified emission)) ERR-ALREADY-VERIFIED)
    
    (map-set emission-records
      { emission-id: emission-id }
      (merge emission { is-verified: true })
    )
    (ok true)
  )
)

;; ========================================
;; READ-ONLY FUNCTIONS - VESSEL QUERIES
;; ========================================

;; Get vessel information
(define-read-only (get-vessel-info (imo-number uint))
  (ok (map-get? vessels { imo-number: imo-number }))
)

;; Get vessel total emissions
(define-read-only (get-vessel-total-emissions (imo-number uint))
  (match (map-get? vessels { imo-number: imo-number })
    vessel (ok (get total-emissions vessel))
    ERR-VESSEL-NOT-FOUND
  )
)

;; Get vessel voyage count
(define-read-only (get-vessel-voyage-count (imo-number uint))
  (match (map-get? vessels { imo-number: imo-number })
    vessel (ok (get voyage-count vessel))
    ERR-VESSEL-NOT-FOUND
  )
)

;; Check if vessel exceeds emission threshold
(define-read-only (check-emission-threshold (imo-number uint))
  (match (map-get? vessels { imo-number: imo-number })
    vessel
      (let
        (
          (total-emissions (get total-emissions vessel))
        )
        (if (>= total-emissions EMISSION-THRESHOLD-CRITICAL)
          (ok { status: "critical", emissions: total-emissions })
          (if (>= total-emissions EMISSION-THRESHOLD-WARNING)
            (ok { status: "warning", emissions: total-emissions })
            (ok { status: "normal", emissions: total-emissions })
          )
        )
      )
    ERR-VESSEL-NOT-FOUND
  )
)

;; Get vessel owner
(define-read-only (get-vessel-owner (imo-number uint))
  (match (map-get? vessels { imo-number: imo-number })
    vessel (ok (get owner vessel))
    ERR-VESSEL-NOT-FOUND
  )
)

;; Check if vessel is active
(define-read-only (is-vessel-active (imo-number uint))
  (match (map-get? vessels { imo-number: imo-number })
    vessel (ok (get is-active vessel))
    ERR-VESSEL-NOT-FOUND
  )
)

;; ========================================
;; READ-ONLY FUNCTIONS - EMISSION QUERIES
;; ========================================

;; Get emission record
(define-read-only (get-emission-record (emission-id uint))
  (ok (map-get? emission-records { emission-id: emission-id }))
)

;; Get voyage emissions
(define-read-only (get-voyage-emissions (voyage-id uint))
  (match (map-get? voyage-vessel-mapping { voyage-id: voyage-id })
    mapping (ok (some mapping))
    (ok none)
  )
)

;; Get vessel voyage history entry
(define-read-only (get-vessel-voyage-history (imo-number uint) (voyage-index uint))
  (ok (map-get? vessel-voyage-history { imo-number: imo-number, voyage-index: voyage-index }))
)

;; Check if emission is verified
(define-read-only (is-emission-verified (emission-id uint))
  (match (map-get? emission-records { emission-id: emission-id })
    emission (ok (get is-verified emission))
    ERR-EMISSION-NOT-FOUND
  )
)

;; ========================================
;; READ-ONLY FUNCTIONS - STATISTICS
;; ========================================

;; Get total vessels registered
(define-read-only (get-total-vessels-registered)
  (ok (var-get total-vessels-registered))
)

;; Get total emissions recorded
(define-read-only (get-total-emissions-recorded)
  (ok (var-get total-emissions-recorded))
)

;; Get total voyages completed
(define-read-only (get-total-voyages-completed)
  (ok (var-get total-voyages-completed))
)

;; Get contract admin
(define-read-only (get-contract-admin)
  (ok (var-get contract-admin))
)

;; Get emission thresholds
(define-read-only (get-emission-thresholds)
  (ok {
    warning: EMISSION-THRESHOLD-WARNING,
    critical: EMISSION-THRESHOLD-CRITICAL
  })
)

