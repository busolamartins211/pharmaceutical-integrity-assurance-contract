;; Distribution Tracking and Chain of Custody Smart Contract
;; Manages end-to-end pharmaceutical distribution tracking, custody transfers, supply chain transparency,
;; anti-counterfeiting measures, temperature monitoring, and recall management for pharmaceutical integrity.

;; ========== CONSTANTS ==========

;; Error constants for comprehensive error handling
(define-constant ERR-UNAUTHORIZED (err u500))
(define-constant ERR-BATCH-NOT-FOUND (err u501))
(define-constant ERR-FACILITY-NOT-FOUND (err u502))
(define-constant ERR-INVALID-CUSTODY-TRANSFER (err u503))
(define-constant ERR-INVALID-TEMPERATURE (err u504))
(define-constant ERR-PRODUCT-RECALLED (err u505))
(define-constant ERR-INVALID-STATUS (err u506))
(define-constant ERR-CONTRACT-PAUSED (err u507))
(define-constant ERR-INVALID-LOCATION (err u508))
(define-constant ERR-FACILITY-ALREADY-EXISTS (err u509))

;; Product status constants
(define-constant STATUS-MANUFACTURED u1)
(define-constant STATUS-IN-TRANSIT u2)
(define-constant STATUS-DISTRIBUTED u3)
(define-constant STATUS-DELIVERED u4)
(define-constant STATUS-RECALLED u5)
(define-constant STATUS-EXPIRED u6)

;; Facility type constants
(define-constant FACILITY-MANUFACTURER u1)
(define-constant FACILITY-DISTRIBUTOR u2)
(define-constant FACILITY-PHARMACY u3)
(define-constant FACILITY-HOSPITAL u4)
(define-constant FACILITY-WAREHOUSE u5)

;; Temperature range constants (in Celsius * 10 for precision)
(define-constant TEMP-MIN-FROZEN -200) ;; -20.0C
(define-constant TEMP-MAX-FROZEN -80)  ;; -8.0C
(define-constant TEMP-MIN-COLD 20)     ;; 2.0C
(define-constant TEMP-MAX-COLD 80)     ;; 8.0C
(define-constant TEMP-MIN-ROOM 150)    ;; 15.0C
(define-constant TEMP-MAX-ROOM 250)    ;; 25.0C

;; Maximum values for validation
(define-constant MAX-BATCH-SIZE u1000000) ;; Maximum batch quantity
(define-constant MAX-FACILITIES u1000) ;; Maximum number of registered facilities

;; ========== DATA MAPS AND VARIABLES ==========

;; Contract owner for administrative functions
(define-data-var contract-owner principal tx-sender)

;; Emergency pause mechanism for critical situations
(define-data-var contract-paused bool false)

;; Global counters for unique ID generation
(define-data-var batch-counter uint u0)
(define-data-var facility-counter uint u0)
(define-data-var transfer-counter uint u0)
(define-data-var recall-counter uint u0)

;; Platform statistics
(define-data-var total-batches-tracked uint u0)
(define-data-var total-facilities-registered uint u0)
(define-data-var total-custody-transfers uint u0)
(define-data-var total-recalls-initiated uint u0)

;; Pharmaceutical batch tracking
(define-map pharmaceutical-batches
  { batch-id: uint }
  {
    batch-number: (string-ascii 32),
    product-name: (string-ascii 64),
    manufacturer-id: uint,
    manufacturing-date: uint,
    expiration-date: uint,
    quantity: uint,
    current-status: uint,
    current-facility: uint,
    temperature-requirement: (string-ascii 16), ;; "frozen", "cold", "room"
    ndc-code: (string-ascii 16), ;; National Drug Code
    lot-number: (string-ascii 32),
    recalled: bool
  }
)

;; Registered facilities in the supply chain
(define-map registered-facilities
  { facility-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    facility-type: uint,
    license-number: (string-ascii 32),
    location: (string-ascii 128),
    gps-coordinates: (string-ascii 32),
    registration-date: uint,
    is-active: bool,
    compliance-score: uint, ;; 0-100 scale
    last-audit-date: uint
  }
)

;; Chain of custody transfers
(define-map custody-transfers
  { transfer-id: uint }
  {
    batch-id: uint,
    from-facility: uint,
    to-facility: uint,
    transfer-date: uint,
    transferred-by: principal,
    received-by: principal,
    quantity-transferred: uint,
    transport-temperature: int, ;; Temperature during transport (Celsius * 10)
    transport-method: (string-ascii 32),
    documentation-hash: (string-ascii 64), ;; Hash of transfer documents
    verified: bool
  }
)

;; Real-time location and status tracking
(define-map location-updates
  { batch-id: uint, timestamp: uint }
  {
    facility-id: uint,
    gps-location: (string-ascii 32),
    temperature: int, ;; Current temperature (Celsius * 10)
    humidity: uint, ;; Relative humidity percentage
    updated-by: principal,
    status-notes: (string-ascii 256)
  }
)

;; Product recall management
(define-map product-recalls
  { recall-id: uint }
  {
    batch-ids: (list 50 uint), ;; Multiple batches can be recalled together
    initiated-by: principal,
    recall-date: uint,
    reason: (string-ascii 256),
    severity-level: uint, ;; 1=low, 2=medium, 3=high, 4=critical
    affected-quantity: uint,
    notification-sent: bool,
    recovery-progress: uint ;; Percentage of recalled products recovered
  }
)

;; Cold chain compliance tracking
(define-map cold-chain-violations
  { batch-id: uint }
  {
    violation-count: uint,
    last-violation-date: uint,
    temperature-breaches: (list 20 { timestamp: uint, temperature: int, duration: uint }),
    compliance-status: bool
  }
)

;; Principal-to-facility mapping for quick lookups
(define-map facility-by-principal
  { owner: principal }
  { facility-id: uint }
)

;; ========== PRIVATE FUNCTIONS ==========

;; Validate facility type
(define-private (is-valid-facility-type (facility-type uint))
  (and (>= facility-type FACILITY-MANUFACTURER) (<= facility-type FACILITY-WAREHOUSE))
)

;; Validate product status
(define-private (is-valid-status (status uint))
  (and (>= status STATUS-MANUFACTURED) (<= status STATUS-EXPIRED))
)

;; Validate temperature range based on requirement
(define-private (is-temperature-compliant (temp int) (requirement (string-ascii 16)))
  (if (is-eq requirement "frozen")
    (and (>= temp TEMP-MIN-FROZEN) (<= temp TEMP-MAX-FROZEN))
    (if (is-eq requirement "cold")
      (and (>= temp TEMP-MIN-COLD) (<= temp TEMP-MAX-COLD))
      (if (is-eq requirement "room")
        (and (>= temp TEMP-MIN-ROOM) (<= temp TEMP-MAX-ROOM))
        false ;; Invalid requirement
      )
    )
  )
)

;; Check if batch is recalled
(define-private (is-batch-recalled (batch-id uint))
  (let ((batch (map-get? pharmaceutical-batches { batch-id: batch-id })))
    (match batch
      batch-data (get recalled batch-data)
      false
    )
  )
)

;; Check if contract is not paused
(define-private (is-contract-active)
  (not (var-get contract-paused))
)

;; Check administrative privileges
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

;; Calculate compliance score based on violations
(define-private (calculate-compliance-score (violations uint))
  (if (is-eq violations u0)
    u100
    (if (<= violations u5)
      (- u100 (* violations u10))
      u50 ;; Minimum score for high violations
    )
  )
)

;; ========== PUBLIC FUNCTIONS ==========

;; Register pharmaceutical facility
(define-public (register-facility
    (name (string-ascii 64))
    (facility-type uint)
    (license-number (string-ascii 32))
    (location (string-ascii 128))
    (gps-coordinates (string-ascii 32))
  )
  (begin
    ;; Validate contract state and parameters
    (asserts! (is-contract-active) ERR-CONTRACT-PAUSED)
    (asserts! (is-none (map-get? facility-by-principal { owner: tx-sender })) ERR-FACILITY-ALREADY-EXISTS)
    (asserts! (is-valid-facility-type facility-type) ERR-INVALID-STATUS)
    
    ;; Generate new facility ID and increment counter
    (let ((new-facility-id (+ (var-get facility-counter) u1)))
      (var-set facility-counter new-facility-id)
      
      ;; Create facility record
      (map-set registered-facilities
        { facility-id: new-facility-id }
        {
          owner: tx-sender,
          name: name,
          facility-type: facility-type,
          license-number: license-number,
          location: location,
          gps-coordinates: gps-coordinates,
          registration-date: block-height,
          is-active: true,
          compliance-score: u100, ;; Perfect score initially
          last-audit-date: u0
        }
      )
      
      ;; Create principal mapping
      (map-set facility-by-principal
        { owner: tx-sender }
        { facility-id: new-facility-id }
      )
      
      ;; Update total facilities count
      (var-set total-facilities-registered (+ (var-get total-facilities-registered) u1))
      
      (ok new-facility-id)
    )
  )
)

;; Create new pharmaceutical batch for tracking
(define-public (create-product-batch
    (batch-number (string-ascii 32))
    (product-name (string-ascii 64))
    (manufacturing-date uint)
    (expiration-date uint)
    (quantity uint)
    (temperature-requirement (string-ascii 16))
    (ndc-code (string-ascii 16))
    (lot-number (string-ascii 32))
  )
  (let ((facility-record (unwrap! (map-get? facility-by-principal { owner: tx-sender }) ERR-FACILITY-NOT-FOUND)))
    ;; Validate contract state and parameters
    (asserts! (is-contract-active) ERR-CONTRACT-PAUSED)
    (asserts! (> quantity u0) ERR-INVALID-STATUS)
    (asserts! (< quantity MAX-BATCH-SIZE) ERR-INVALID-STATUS)
    (asserts! (< manufacturing-date expiration-date) ERR-INVALID-STATUS)
    
    ;; Generate new batch ID and increment counter
    (let ((new-batch-id (+ (var-get batch-counter) u1))
          (facility-id (get facility-id facility-record)))
      (var-set batch-counter new-batch-id)
      
      ;; Create batch record
      (map-set pharmaceutical-batches
        { batch-id: new-batch-id }
        {
          batch-number: batch-number,
          product-name: product-name,
          manufacturer-id: facility-id,
          manufacturing-date: manufacturing-date,
          expiration-date: expiration-date,
          quantity: quantity,
          current-status: STATUS-MANUFACTURED,
          current-facility: facility-id,
          temperature-requirement: temperature-requirement,
          ndc-code: ndc-code,
          lot-number: lot-number,
          recalled: false
        }
      )
      
      ;; Initialize cold chain compliance tracking
      (map-set cold-chain-violations
        { batch-id: new-batch-id }
        {
          violation-count: u0,
          last-violation-date: u0,
          temperature-breaches: (list),
          compliance-status: true
        }
      )
      
      ;; Update total batches count
      (var-set total-batches-tracked (+ (var-get total-batches-tracked) u1))
      
      (ok new-batch-id)
    )
  )
)

;; Record custody transfer between facilities
(define-public (record-custody-transfer
    (batch-id uint)
    (to-facility-id uint)
    (quantity-transferred uint)
    (transport-temperature int)
    (transport-method (string-ascii 32))
    (documentation-hash (string-ascii 64))
  )
  (let ((batch (unwrap! (map-get? pharmaceutical-batches { batch-id: batch-id }) ERR-BATCH-NOT-FOUND))
        (from-facility-record (unwrap! (map-get? facility-by-principal { owner: tx-sender }) ERR-FACILITY-NOT-FOUND))
        (to-facility (unwrap! (map-get? registered-facilities { facility-id: to-facility-id }) ERR-FACILITY-NOT-FOUND)))
    
    ;; Validate authorization and batch state
    (asserts! (is-contract-active) ERR-CONTRACT-PAUSED)
    (asserts! (not (is-batch-recalled batch-id)) ERR-PRODUCT-RECALLED)
    (asserts! (is-eq (get current-facility batch) (get facility-id from-facility-record)) ERR-INVALID-CUSTODY-TRANSFER)
    (asserts! (<= quantity-transferred (get quantity batch)) ERR-INVALID-CUSTODY-TRANSFER)
    
    ;; Validate temperature compliance
    (asserts! (is-temperature-compliant transport-temperature (get temperature-requirement batch)) ERR-INVALID-TEMPERATURE)
    
    ;; Generate new transfer ID
    (let ((new-transfer-id (+ (var-get transfer-counter) u1)))
      (var-set transfer-counter new-transfer-id)
      
      ;; Record custody transfer
      (map-set custody-transfers
        { transfer-id: new-transfer-id }
        {
          batch-id: batch-id,
          from-facility: (get facility-id from-facility-record),
          to-facility: to-facility-id,
          transfer-date: block-height,
          transferred-by: tx-sender,
          received-by: (get owner to-facility),
          quantity-transferred: quantity-transferred,
          transport-temperature: transport-temperature,
          transport-method: transport-method,
          documentation-hash: documentation-hash,
          verified: false ;; To be verified by receiving facility
        }
      )
      
      ;; Update batch location and status
      (map-set pharmaceutical-batches
        { batch-id: batch-id }
        (merge batch {
          current-facility: to-facility-id,
          current-status: STATUS-IN-TRANSIT
        })
      )
      
      ;; Update total transfers count
      (var-set total-custody-transfers (+ (var-get total-custody-transfers) u1))
      
      (ok new-transfer-id)
    )
  )
)

;; Update real-time location and status
(define-public (update-location-status
    (batch-id uint)
    (gps-location (string-ascii 32))
    (temperature int)
    (humidity uint)
    (status-notes (string-ascii 256))
  )
  (let ((batch (unwrap! (map-get? pharmaceutical-batches { batch-id: batch-id }) ERR-BATCH-NOT-FOUND))
        (facility-record (unwrap! (map-get? facility-by-principal { owner: tx-sender }) ERR-FACILITY-NOT-FOUND)))
    
    ;; Validate authorization and batch state
    (asserts! (is-contract-active) ERR-CONTRACT-PAUSED)
    (asserts! (is-eq (get current-facility batch) (get facility-id facility-record)) ERR-UNAUTHORIZED)
    (asserts! (not (is-batch-recalled batch-id)) ERR-PRODUCT-RECALLED)
    
    ;; Record location update
    (map-set location-updates
      { batch-id: batch-id, timestamp: block-height }
      {
        facility-id: (get facility-id facility-record),
        gps-location: gps-location,
        temperature: temperature,
        humidity: humidity,
        updated-by: tx-sender,
        status-notes: status-notes
      }
    )
    
    ;; Check for temperature violations
    (if (not (is-temperature-compliant temperature (get temperature-requirement batch)))
      ;; Record temperature violation
      (let ((violations (default-to
                          {
                            violation-count: u0,
                            last-violation-date: u0,
                            temperature-breaches: (list),
                            compliance-status: true
                          }
                          (map-get? cold-chain-violations { batch-id: batch-id }))))
        (map-set cold-chain-violations
          { batch-id: batch-id }
          (merge violations {
            violation-count: (+ (get violation-count violations) u1),
            last-violation-date: block-height,
            compliance-status: false
          })
        )
      )
      true
    )
    
    (ok true)
  )
)

;; Initiate product recall
(define-public (initiate-product-recall
    (batch-ids (list 50 uint))
    (reason (string-ascii 256))
    (severity-level uint)
  )
  (begin
    ;; Validate authorization and parameters
    (asserts! (is-contract-active) ERR-CONTRACT-PAUSED)
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (asserts! (and (>= severity-level u1) (<= severity-level u4)) ERR-INVALID-STATUS)
    
    ;; Generate new recall ID
    (let ((new-recall-id (+ (var-get recall-counter) u1))
          (total-affected-quantity (fold + (map get-batch-quantity batch-ids) u0)))
      (var-set recall-counter new-recall-id)
      
      ;; Create recall record
      (map-set product-recalls
        { recall-id: new-recall-id }
        {
          batch-ids: batch-ids,
          initiated-by: tx-sender,
          recall-date: block-height,
          reason: reason,
          severity-level: severity-level,
          affected-quantity: total-affected-quantity,
          notification-sent: false,
          recovery-progress: u0
        }
      )
      
      ;; Mark batches as recalled
      (map mark-batch-recalled batch-ids)
      
      ;; Update total recalls count
      (var-set total-recalls-initiated (+ (var-get total-recalls-initiated) u1))
      
      (ok new-recall-id)
    )
  )
)

;; Helper function to get batch quantity
(define-private (get-batch-quantity (batch-id uint))
  (let ((batch (map-get? pharmaceutical-batches { batch-id: batch-id })))
    (match batch
      batch-data (get quantity batch-data)
      u0
    )
  )
)

;; Helper function to mark batch as recalled
(define-private (mark-batch-recalled (batch-id uint))
  (let ((batch (map-get? pharmaceutical-batches { batch-id: batch-id })))
    (match batch
      batch-data
      (map-set pharmaceutical-batches
        { batch-id: batch-id }
        (merge batch-data {
          recalled: true,
          current-status: STATUS-RECALLED
        })
      )
      false
    )
  )
)

;; ========== READ-ONLY FUNCTIONS ==========

;; Get batch information
(define-read-only (get-batch-info (batch-id uint))
  (map-get? pharmaceutical-batches { batch-id: batch-id })
)

;; Get facility information
(define-read-only (get-facility-info (facility-id uint))
  (map-get? registered-facilities { facility-id: facility-id })
)

;; Get custody transfer details
(define-read-only (get-transfer-info (transfer-id uint))
  (map-get? custody-transfers { transfer-id: transfer-id })
)

;; Get recall information
(define-read-only (get-recall-info (recall-id uint))
  (map-get? product-recalls { recall-id: recall-id })
)

;; Get cold chain compliance status
(define-read-only (get-cold-chain-status (batch-id uint))
  (map-get? cold-chain-violations { batch-id: batch-id })
)

;; Get facility by principal
(define-read-only (get-facility-by-principal (owner principal))
  (map-get? facility-by-principal { owner: owner })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-batches: (var-get total-batches-tracked),
    total-facilities: (var-get total-facilities-registered),
    total-transfers: (var-get total-custody-transfers),
    total-recalls: (var-get total-recalls-initiated),
    contract-paused: (var-get contract-paused)
  }
)

;; Verify batch authenticity and track complete chain of custody
(define-read-only (verify-batch-authenticity (batch-id uint))
  (let ((batch (map-get? pharmaceutical-batches { batch-id: batch-id })))
    (match batch
      batch-data
      {
        is-authentic: true,
        is-recalled: (get recalled batch-data),
        current-status: (get current-status batch-data),
        manufacturing-date: (get manufacturing-date batch-data),
        expiration-date: (get expiration-date batch-data),
        cold-chain-compliant: (get compliance-status 
                               (default-to { compliance-status: true } 
                                          (map-get? cold-chain-violations { batch-id: batch-id })))
      }
      {
        is-authentic: false,
        is-recalled: false,
        current-status: u0,
        manufacturing-date: u0,
        expiration-date: u0,
        cold-chain-compliant: false
      }
    )
  )
)

;; ========== ADMIN FUNCTIONS ==========

;; Emergency pause/unpause contract
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (var-set contract-paused paused)
    (ok paused)
  )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED)
    (var-set contract-owner new-owner)
    (ok new-owner)
  )
)
